import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/branch_model.dart';

class BranchRepository {
  final FirebaseFirestore _firestore;

  BranchRepository(this._firestore);

  CollectionReference get _collection => _firestore.collection('branches');

  Stream<List<BranchModel>> watchActiveBranches() {
    return _collection
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => BranchModel.fromFirestore(
                doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }

  Stream<List<BranchModel>> watchAllBranches() {
    return _collection.snapshots().map((snap) => snap.docs
        .map((doc) => BranchModel.fromFirestore(
            doc.data() as Map<String, dynamic>, doc.id))
        .toList());
  }

  Future<void> addBranch(BranchModel branch) async {
    await _collection.add(branch.toFirestore());
  }

  Future<void> updateBranch(BranchModel branch) async {
    await _collection.doc(branch.id).update(branch.toFirestore());
  }

  Future<void> toggleBranchStatus(String id, bool isActive) async {
    await _collection.doc(id).update({'isActive': isActive});
  }
}
