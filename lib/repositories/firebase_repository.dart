import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/demo_state.dart';
import '../models/app_state.dart';
import '../models/models.dart';
import '../storage/firestore_codec.dart';
import 'app_repository.dart';
import 'memory_repository.dart';

/// Repository Cloud Firestore + Firebase Auth yang mempertahankan cache sinkron
/// di memori untuk kompatibilitas penuh dengan seluruh Provider DevGuild.
class FirebaseRepository extends MemoryRepository {
  static const _colUsers = 'users';
  static const _colTickets = 'tickets';
  static const _colProjects = 'projects';
  static const _colRoleRequests = 'roleRequests';
  static const _colReplyReports = 'replyReports';
  static const _colRoleRevocations = 'roleRevocations';

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final saveStatus = ValueNotifier(SaveStatus.saved);
  final List<StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _subscriptions = [];
  final Set<VoidCallback> _remoteListeners = {};

  Map<String, Map<String, Map<String, dynamic>>> _syncedDocs = {};
  int _requestedVersion = 0;
  int _savedVersion = 0;
  bool _closed = false;
  Future<void>? _pending;
  Object? _lastError;

  FirebaseRepository._(super.state, this._firestore, this._auth) {
    _syncedDocs = _encodeAll(state);
  }

  /// Membuka koneksi Firestore, memuat state awal (atau mengisi data demo jika
  /// koleksi `users` masih kosong), dan memasang listener real-time.
  static Future<FirebaseRepository> open({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    bool seedDemoIfEmpty = true,
  }) async {
    final db = firestore ?? FirebaseFirestore.instance;
    final firebaseAuth = auth ?? FirebaseAuth.instance;

    final results = await Future.wait([
      db.collection(_colUsers).get(),
      db.collection(_colTickets).get(),
      db.collection(_colProjects).get(),
      db.collection(_colRoleRequests).get(),
      db.collection(_colReplyReports).get(),
      db.collection(_colRoleRevocations).get(),
    ]);

    final usersSnap = results[0];
    final AppState initialState;
    final bool shouldSeed = usersSnap.docs.isEmpty && seedDemoIfEmpty;

    if (shouldSeed) {
      initialState = createDemoState();
    } else {
      initialState = AppState(
        users: usersSnap.docs
            .map((d) => FirestoreCodec.decodeUser(d.id, d.data()))
            .toList(),
        tickets:
            results[1].docs
                .map((d) => FirestoreCodec.decodeTicket(d.id, d.data()))
                .toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        projects:
            results[2].docs
                .map((d) => FirestoreCodec.decodeProject(d.id, d.data()))
                .toList()
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        roleRequests: results[3].docs
            .map((d) => FirestoreCodec.decodeRoleRequest(d.id, d.data()))
            .toList(),
        replyReports: results[4].docs
            .map((d) => FirestoreCodec.decodeReplyReport(d.id, d.data()))
            .toList(),
        roleRevocations: results[5].docs
            .map((d) => FirestoreCodec.decodeRoleRevocation(d.id, d.data()))
            .toList(),
      );
    }

    final repo = FirebaseRepository._(initialState, db, firebaseAuth);
    if (shouldSeed) {
      await repo._writeAllToFirestore(initialState);
    }
    repo._attachListeners();
    return repo;
  }

  @override
  ValueListenable<SaveStatus> get saveStatusListenable => saveStatus;

  @override
  String get saveErrorMessage => _lastError is FirebaseException
      ? 'Gagal menyinkronkan ke Firebase: ${(_lastError as FirebaseException).message ?? 'periksa koneksi internet.'}'
      : 'Perubahan belum tersinkron ke server. Periksa koneksi lalu coba lagi.';

  @override
  void addRemoteListener(VoidCallback listener) =>
      _remoteListeners.add(listener);

  @override
  void removeRemoteListener(VoidCallback listener) =>
      _remoteListeners.remove(listener);

  void _notifyRemoteListeners() {
    for (final listener in List.of(_remoteListeners)) {
      listener();
    }
  }

  @override
  Future<void> onUserAuthenticated(String nis, String password) async {
    final email = '${nis.trim()}@devguild.app';
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
        try {
          await _auth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
        } catch (_) {
          // Abaikan error auth sekunder agar tidak mengganggu sesi aplikasi lokal.
        }
      }
    } catch (_) {
      // Abaikan saat offline / belum dikonfigurasi.
    }
  }

  @override
  Future<void> onUserLoggedOut() async {
    try {
      if (_auth.currentUser != null) {
        await _auth.signOut();
      }
    } catch (_) {}
  }

  @override
  void markChanged() {
    if (_closed) throw StateError('Repository sudah ditutup.');
    _requestedVersion++;
    _startSave();
  }

  void _startSave() {
    if (_pending != null || _requestedVersion == _savedVersion) return;
    saveStatus.value = SaveStatus.saving;
    _pending = Future<void>.microtask(_saveLoop).whenComplete(() {
      _pending = null;
      if (_lastError == null && _savedVersion < _requestedVersion) _startSave();
    });
  }

  Future<void> _saveLoop() async {
    try {
      while (_savedVersion < _requestedVersion) {
        final version = _requestedVersion;
        final nextDocs = _encodeAll(state);
        await _commitDiff(_syncedDocs, nextDocs);
        _syncedDocs = nextDocs;
        _savedVersion = version;
      }
      _lastError = null;
      saveStatus.value = SaveStatus.saved;
    } catch (error) {
      _lastError = error;
      saveStatus.value = SaveStatus.failed;
    }
  }

  Future<void> _writeAllToFirestore(AppState target) async {
    final encoded = _encodeAll(target);
    await _commitDiff({}, encoded);
    _syncedDocs = encoded;
  }

  Future<void> _commitDiff(
    Map<String, Map<String, Map<String, dynamic>>> previous,
    Map<String, Map<String, Map<String, dynamic>>> next,
  ) async {
    final batch = _firestore.batch();
    var ops = 0;

    for (final entry in next.entries) {
      final collection = entry.key;
      final prevDocs = previous[collection] ?? const {};
      for (final docEntry in entry.value.entries) {
        final docId = docEntry.key;
        final docData = docEntry.value;
        final prevData = prevDocs[docId];
        if (prevData == null || !mapEquals(prevData, docData)) {
          batch.set(_firestore.collection(collection).doc(docId), docData);
          ops++;
        }
      }
    }

    if (ops > 0) {
      await batch.commit();
    }
  }

  void _attachListeners() {
    _listenCollection<UserModel>(
      _colUsers,
      (doc) => FirestoreCodec.decodeUser(doc.id, doc.data()),
      (items) {
        state.users
          ..clear()
          ..addAll(items);
      },
    );
    _listenCollection<TicketModel>(
      _colTickets,
      (doc) => FirestoreCodec.decodeTicket(doc.id, doc.data()),
      (items) {
        items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        state.tickets
          ..clear()
          ..addAll(items);
      },
    );
    _listenCollection<ProjectModel>(
      _colProjects,
      (doc) => FirestoreCodec.decodeProject(doc.id, doc.data()),
      (items) {
        items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        state.projects
          ..clear()
          ..addAll(items);
      },
    );
    _listenCollection<RoleRequestModel>(
      _colRoleRequests,
      (doc) => FirestoreCodec.decodeRoleRequest(doc.id, doc.data()),
      (items) {
        state.roleRequests
          ..clear()
          ..addAll(items);
      },
    );
    _listenCollection<ReplyReportModel>(
      _colReplyReports,
      (doc) => FirestoreCodec.decodeReplyReport(doc.id, doc.data()),
      (items) {
        state.replyReports
          ..clear()
          ..addAll(items);
      },
    );
    _listenCollection<RoleRevocationModel>(
      _colRoleRevocations,
      (doc) => FirestoreCodec.decodeRoleRevocation(doc.id, doc.data()),
      (items) {
        state.roleRevocations
          ..clear()
          ..addAll(items);
      },
    );
  }

  void _listenCollection<T>(
    String collection,
    T Function(QueryDocumentSnapshot<Map<String, dynamic>> doc) decode,
    void Function(List<T> items) replace,
  ) {
    final sub = _firestore.collection(collection).snapshots().listen((snap) {
      if (_closed || snap.metadata.hasPendingWrites) return;
      final items = snap.docs.map(decode).toList();
      replace(items);
      _syncedDocs = _encodeAll(state);
      _notifyRemoteListeners();
    });
    _subscriptions.add(sub);
  }

  static Map<String, Map<String, Map<String, dynamic>>> _encodeAll(
    AppState state,
  ) => {
    _colUsers: {
      for (final u in state.users) u.id: FirestoreCodec.encodeUser(u),
    },
    _colTickets: {
      for (final t in state.tickets) t.id: FirestoreCodec.encodeTicket(t),
    },
    _colProjects: {
      for (final p in state.projects) p.id: FirestoreCodec.encodeProject(p),
    },
    _colRoleRequests: {
      for (final r in state.roleRequests)
        r.id: FirestoreCodec.encodeRoleRequest(r),
    },
    _colReplyReports: {
      for (final r in state.replyReports)
        r.id: FirestoreCodec.encodeReplyReport(r),
    },
    _colRoleRevocations: {
      for (final r in state.roleRevocations)
        r.id: FirestoreCodec.encodeRoleRevocation(r),
    },
  };

  @override
  Future<void> flush() async {
    if (_closed) throw StateError('Repository sudah ditutup.');
    _startSave();
    while (_pending != null) {
      await _pending;
    }
    if (_savedVersion != _requestedVersion) {
      throw _lastError ?? StateError('Data belum tersinkron.');
    }
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    try {
      await flush();
    } catch (_) {
      // Tetap tutup subscription saat aplikasi keluar.
    } finally {
      _closed = true;
      for (final sub in _subscriptions) {
        await sub.cancel();
      }
      _subscriptions.clear();
      saveStatus.dispose();
    }
  }
}
