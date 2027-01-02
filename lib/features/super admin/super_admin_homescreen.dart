import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:cinevo/core/theme/app_colors.dart';
import 'package:cinevo/features/authentication/screens/login_screen.dart';
import 'package:cinevo/features/authentication/services/auth_service.dart';
import 'package:cinevo/features/authentication/widgets/lottie_dots_background.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class SuperAdminHomeScreen extends StatefulWidget {
  const SuperAdminHomeScreen({super.key});

  @override
  State<SuperAdminHomeScreen> createState() => _SuperAdminHomeScreenState();
}

class _SuperAdminHomeScreenState extends State<SuperAdminHomeScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService();

  String _selectedFilter = 'pending_approval';
  String _searchQuery = '';
  bool _isSigningOut = false;
  final Set<String> _processingUids = <String>{};

  Future<void> _handleSignOut() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);
    try {
      await _authService.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Sign out failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? AppColors.errorDark : AppColors.cardBlue,
          content: Text(
            message,
            style: const TextStyle(color: AppColors.pureWhite),
          ),
        ),
      );
  }

  Future<void> _updateApplicationStatus({
    required String uid,
    required String newStatus,
    String? rejectionReason,
  }) async {
    if (_processingUids.contains(uid)) return;
    setState(() => _processingUids.add(uid));

    try {
      final theatresSnap = await _firestore
          .collection('theatre_applications')
          .doc(uid)
          .collection('theatres')
          .get();

      final batch = _firestore.batch();
      final now = FieldValue.serverTimestamp();

      final appRef = _firestore.collection('theatre_applications').doc(uid);
      batch.set(appRef, {
        'status': newStatus,
        'currentStep': newStatus == 'active' ? 3 : 2,
        'reviewedAt': now,
        if (rejectionReason != null && rejectionReason.isNotEmpty)
          'rejectionReason': rejectionReason,
        if (newStatus == 'active') 'rejectionReason': FieldValue.delete(),
      }, SetOptions(merge: true));

      for (final doc in theatresSnap.docs) {
        batch.set(doc.reference, {
          'status': newStatus,
          'reviewedAt': now,
        }, SetOptions(merge: true));
      }

      final userRef = _firestore.collection('users').doc(uid);
      batch.set(userRef, {
        'role': 'theatre_admin',
        'status': newStatus,
        'reviewedAt': now,
      }, SetOptions(merge: true));

      await batch.commit();

      _showSnackBar(
        newStatus == 'active'
            ? 'Theatre application approved and activated.'
            : 'Theatre application rejected.',
      );
    } catch (e) {
      _showSnackBar('Failed to update status: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _processingUids.remove(uid));
      }
    }
  }

  Future<void> _confirmReject(String uid, String ownerName) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.deepNavy,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.neonPurple.withValues(alpha: 0.5)),
        ),
        title: Text(
          'Reject $ownerName?',
          style: const TextStyle(color: AppColors.pureWhite),
        ),
        content: TextField(
          controller: controller,
          maxLines: 3,
          style: const TextStyle(color: AppColors.pureWhite),
          decoration: InputDecoration(
            hintText: 'Optional reason (e.g., unclear license PDF)',
            hintStyle: const TextStyle(color: AppColors.mutedText),
            filled: true,
            fillColor: AppColors.midnightNavy,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.mutedText),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorDark,
              foregroundColor: AppColors.pureWhite,
            ),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (reason == null) return;
    await _updateApplicationStatus(
      uid: uid,
      newStatus: 'rejected',
      rejectionReason: reason,
    );
  }

  void _openApplicationDetails(
    BuildContext context,
    String uid,
    Map<String, dynamic> appData,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.deepNavy,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final ownerName = (appData['ownerName'] ?? 'Unknown').toString();
        final email = (appData['businessEmail'] ?? '').toString();
        final phone = (appData['ownerMobile'] ?? '').toString();
        final appId = (appData['applicationId'] ?? uid).toString();
        final status = (appData['status'] ?? 'pending_approval').toString();

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          minChildSize: 0.45,
          maxChildSize: 0.94,
          builder: (_, scrollController) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppColors.mutedText.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ownerName,
                            style: const TextStyle(
                              color: AppColors.pureWhite,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '$appId · $email',
                            style: const TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _StatusBadge(status: status),
                  ],
                ),
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Mobile: $phone',
                    style: const TextStyle(
                      color: AppColors.softLavender,
                      fontSize: 13,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                const Text(
                  'REGISTERED THEATRES',
                  style: TextStyle(
                    color: AppColors.neonPurple,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child:
                      StreamBuilder <
                      QuerySnapshot >>
                          (
                            stream: _firestore
                                .collection('theatre_applications')
                                .doc(uid)
                                .collection('theatres')
                                .snapshots(),
                            builder: (_, snap) {
                              if (snap.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.neonPurple,
                                  ),
                                );
                              }
                              final docs = snap.data?.docs ?? const [];
                              if (docs.isEmpty) {
                                return const Center(
                                  child: Text(
                                    'No theatre documents found.',
                                    style: TextStyle(
                                      color: AppColors.mutedText,
                                    ),
                                  ),
                                );
                              }
                              return ListView.separated(
                                controller: scrollController,
                                itemCount: docs.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (_, i) =>
                                    _TheatreDetailCard(data: docs[i].data()),
                              );
                            },
                          ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _processingUids.contains(uid)
                            ? null
                            : () async {
                                Navigator.pop(sheetCtx);
                                await _confirmReject(uid, ownerName);
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.errorDark,
                          side: const BorderSide(color: AppColors.errorDark),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: const Text('Reject'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: _processingUids.contains(uid)
                            ? null
                            : () async {
                                Navigator.pop(sheetCtx);
                                await _updateApplicationStatus(
                                  uid: uid,
                                  newStatus: 'active',
                                );
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.neonPurple,
                          foregroundColor: AppColors.pureWhite,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: const Text('Approve & Activate'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.midnightNavy,
      body: LottieDotsBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: _buildHeader(),
              ),
              _buildMetricsRow(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  onChanged: (v) =>
                      setState(() => _searchQuery = v.trim().toLowerCase()),
                  style: const TextStyle(color: AppColors.pureWhite),
                  decoration: InputDecoration(
                    hintText: 'Search owner, email, or application ID...',
                    hintStyle: const TextStyle(color: AppColors.mutedText),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.softLavender,
                    ),
                    filled: true,
                    fillColor: AppColors.cardBlue.withValues(alpha: 0.45),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: AppColors.neonPurple.withValues(alpha: 0.4),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: AppColors.neonPurple.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                ),
              ),
              _buildFilterChips(),
              const SizedBox(height: 8),
              Expanded(child: _buildApplicationsList()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.cardBlue.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.pureWhite.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.admin_panel_settings_rounded,
                color: AppColors.neonPurple,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'CINEVO · SUPER ADMIN',
                  style: TextStyle(
                    color: AppColors.pureWhite,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    fontSize: 15,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Sign out',
                onPressed: _isSigningOut ? null : _handleSignOut,
                icon: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.softLavender,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricsRow() {
    return StreamBuilder <
        QuerySnapshot >>
            (
              stream: _firestore.collection('theatre_applications').snapshots(),
              builder: (_, snap) {
                final docs = snap.data?.docs ?? const [];
                int pending = 0;
                int active = 0;
                int rejected = 0;

                for (final doc in docs) {
                  final status = (doc.data()['status'] ?? 'pending_approval')
                      .toString()
                      .toLowerCase();
                  if (status == 'active' || status == 'approved') {
                    active++;
                  } else if (status == 'rejected') {
                    rejected++;
                  } else {
                    pending++;
                  }
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _MetricTile(
                          label: 'Pending',
                          count: pending,
                          color: AppColors.warningContainer,
                          textColor: AppColors.onWarningContainer,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricTile(
                          label: 'Approved',
                          count: active,
                          color: AppColors.neonPurple.withValues(alpha: 0.25),
                          textColor: AppColors.pureWhite,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricTile(
                          label: 'Rejected',
                          count: rejected,
                          color: AppColors.errorDark.withValues(alpha: 0.35),
                          textColor: AppColors.pureWhite,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
  }

  Widget _buildFilterChips() {
    const filters = <(String, String)>[
      ('pending_approval', 'Pending'),
      ('active', 'Approved'),
      ('rejected', 'Rejected'),
      ('all', 'All'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final (value, label) in filters) ...[
            ChoiceChip(
              label: Text(label),
              selected: _selectedFilter == value,
              onSelected: (_) => setState(() => _selectedFilter = value),
              selectedColor: AppColors.neonPurple,
              backgroundColor: AppColors.cardBlue.withValues(alpha: 0.4),
              labelStyle: TextStyle(
                color: _selectedFilter == value
                    ? AppColors.pureWhite
                    : AppColors.mutedText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildApplicationsList() {
    return StreamBuilder <
        QuerySnapshot >
            (
              stream: _firestore
                  .collection('theatre_applications')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (_, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.neonPurple,
                    ),
                  );
                }

                final allDocs = snap.data?.docs ?? const [];
                final filtered = allDocs.where((doc) {
                  final data = doc.data();
                  final status = (data['status'] ?? 'pending_approval')
                      .toString()
                      .toLowerCase();

                  final matchesFilter = switch (_selectedFilter) {
                    'all' => true,
                    'active' => status == 'active' || status == 'approved',
                    _ => status == _selectedFilter,
                  };

                  if (!matchesFilter) return false;
                  if (_searchQuery.isEmpty) return true;

                  final haystack = [
                    data['ownerName'],
                    data['businessEmail'],
                    data['applicationId'],
                    doc.id,
                  ].join(' ').toLowerCase();
                  return haystack.contains(_searchQuery);
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text(
                      'No theatre applications match this filter.',
                      style: TextStyle(color: AppColors.mutedText),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, index) {
                    final doc = filtered[index];
                    final uid = doc.id;
                    final data = doc.data();
                    final isBusy = _processingUids.contains(uid);
                    final ownerName = (data['ownerName'] ?? 'Partner')
                        .toString();
                    final email = (data['businessEmail'] ?? '').toString();
                    final appId = (data?['applicationId'] ?? uid).toString();
                    final totalTheatres =
                        (data['totalTheatres'] as num?)?.toInt() ?? 1;
                    final status = (data['status'] ?? 'pending_approval')
                        .toString();

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.cardBlue.withValues(alpha: 0.42),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.neonPurple.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  ownerName,
                                  style: const TextStyle(
                                    color: AppColors.pureWhite,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              _StatusBadge(status: status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$appId · $totalTheatres ${totalTheatres == 1 ? 'theatre' : 'theatres'}',
                            style: const TextStyle(
                              color: AppColors.softLavender,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (email.isNotEmpty)
                            Text(
                              email,
                              style: const TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 12.5,
                              ),
                            ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: isBusy
                                    ? null
                                    : () => _openApplicationDetails(
                                        context,
                                        uid,
                                        data,
                                      ),
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 18,
                                ),
                                label: const Text('Inspect & Docs'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.pureWhite,
                                  side: BorderSide(
                                    color: AppColors.softLavender.withValues(
                                      alpha: 0.5,
                                    ),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              if (status != 'rejected')
                                TextButton(
                                  onPressed: isBusy
                                      ? null
                                      : () => _confirmReject(uid, ownerName),
                                  child: const Text(
                                    'Reject',
                                    style: TextStyle(
                                      color: AppColors.errorDark,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 6),
                              if (status != 'active' && status != 'approved')
                                ElevatedButton(
                                  onPressed: isBusy
                                      ? null
                                      : () => _updateApplicationStatus(
                                          uid: uid,
                                          newStatus: 'active',
                                        ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.neonPurple,
                                    foregroundColor: AppColors.pureWhite,
                                  ),
                                  child: isBusy
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.pureWhite,
                                          ),
                                        )
                                      : const Text('Approve'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final Color textColor;

  const _MetricTile({
    required this.label,
    required this.count,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            count.toString(),
            style: TextStyle(
              color: textColor,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: textColor.withValues(alpha: 0.88),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final isApproved = normalized == 'active' || normalized == 'approved';
    final isRejected = normalized == 'rejected';

    final bg = isApproved
        ? AppColors.neonPurple.withValues(alpha: 0.28)
        : isRejected
        ? AppColors.errorDark.withValues(alpha: 0.35)
        : AppColors.warningContainer;
    final fg = isApproved
        ? AppColors.pureWhite
        : isRejected
        ? AppColors.pureWhite
        : AppColors.onWarningContainer;
    final label = isApproved
        ? 'Approved'
        : isRejected
        ? 'Rejected'
        : 'Pending';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TheatreDetailCard extends StatelessWidget {
  final Map<String, dynamic> data;

  const _TheatreDetailCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final name = (data['theatreName'] ?? 'Theatre').toString();
    final address = (data['theatreAddress'] ?? '').toString();
    final license = (data['licenseOrTaxId'] ?? '').toString();
    final docName = (data['verificationDocName'] ?? '').toString();
    final docBase64 = data['verificationDocBase64'] as String?;
    final lat = (data['latitude'] as num?)?.toDouble();
    final lng = (data['longitude'] as num?)?.toDouble();
    final auditoriums = (data['auditoriums'] as List<dynamic>?) ?? const [];

    Uint8List? decodedBytes;
    if (docBase64 != null && docBase64.isNotEmpty) {
      try {
        decodedBytes = base64Decode(docBase64);
      } catch (_) {
        decodedBytes = null;
      }
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.midnightNavy.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.cardBorderGlow.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: const TextStyle(
              color: AppColors.pureWhite,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              address,
              style: const TextStyle(color: AppColors.mutedText, fontSize: 13),
            ),
          ],
          if (lat != null && lng != null) ...[
            const SizedBox(height: 4),
            Text(
              'Coords: ${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
              style: const TextStyle(
                color: AppColors.softLavender,
                fontSize: 12,
              ),
            ),
          ],
          if (license.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'License / Tax ID: $license',
              style: const TextStyle(
                color: AppColors.pureWhite,
                fontSize: 12.5,
              ),
            ),
          ],
          if (auditoriums.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: auditoriums.map((a) {
                final map = a is Map ? a : const {};
                final audiName = (map['name'] ?? 'Screen').toString();
                final cap = map['capacity'] ?? 0;
                return Chip(
                  backgroundColor: AppColors.cardBlue.withValues(alpha: 0.6),
                  label: Text(
                    '$audiName · $cap seats',
                    style: const TextStyle(
                      color: AppColors.pureWhite,
                      fontSize: 11.5,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.picture_as_pdf_rounded,
                color: AppColors.softLavender,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  docName.isNotEmpty
                      ? '$docName (${decodedBytes != null ? '${(decodedBytes.length / 1024).toStringAsFixed(0)} KB' : 'PDF'})'
                      : 'No PDF attached',
                  style: const TextStyle(
                    color: AppColors.pureWhite,
                    fontSize: 12.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
