import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:qr_flutter/qr_flutter.dart';

class SwapQrPage extends StatefulWidget {
  final String currentUserName;
  final String peerName;
  final String peerId;
  final List<String> matchedSkills;
  final int radiusMiles;

  const SwapQrPage({
    super.key,
    required this.currentUserName,
    required this.peerName,
    required this.peerId,
    required this.matchedSkills,
    this.radiusMiles = 10,
  });

  @override
  State<SwapQrPage> createState() => _SwapQrPageState();
}

class _SwapQrPageState extends State<SwapQrPage> {
  static const int _initialCountdownSeconds = 60;

  int _secondsRemaining = _initialCountdownSeconds;
  int _tokenCycle = 1;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    setState(() {
      _secondsRemaining = _initialCountdownSeconds;
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
      }
    });
  }

  void _regenerateQrCode() {
    setState(() {
      _tokenCycle++;
    });
    _startCountdown();
  }

  Future<void> _showRatingAndReviewDialog() async {
    int selectedRating = 5;
    bool isSubmitting = false;
    final TextEditingController reviewController = TextEditingController();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF161B2E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(
                  color: Colors.amberAccent.withValues(alpha: 0.75),
                  width: 1.5,
                ),
              ),
              title: Text(
                'Rate ${widget.peerName}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'How was your skill swap match experience?',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        final starValue = index + 1;
                        final isFilled = starValue <= selectedRating;
                        return IconButton(
                          onPressed: isSubmitting
                              ? null
                              : () {
                                  setModalState(() {
                                    selectedRating = starValue;
                                  });
                                },
                          icon: Icon(
                            isFilled ? Icons.star_rounded : Icons.star_border_rounded,
                            color: Colors.amberAccent,
                            size: 34,
                          ),
                        );
                      }),
                    ),
                    Center(
                      child: Text(
                        '$selectedRating out of 5 stars',
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Write a Review',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: reviewController,
                      maxLines: 3,
                      enabled: !isSubmitting,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        hintText:
                            'Share feedback on communication, helpfulness, or swap prep...',
                        hintStyle: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                        filled: true,
                        fillColor: Colors.black.withValues(alpha: 0.3),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: Colors.amber.withValues(alpha: 0.25),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Colors.amberAccent),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                          if (mounted) Navigator.pop(this.context);
                        },
                  child: const Text(
                    'Skip',
                    style: TextStyle(color: Colors.white60),
                  ),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          setModalState(() => isSubmitting = true);
                          final reviewText = reviewController.text.trim();
                          try {
                            await FirebaseFirestore.instance
                                .collection('reviews')
                                .add({
                              'reviewerId':
                                  FirebaseAuth.instance.currentUser?.uid,
                              'reviewerName': widget.currentUserName,
                              'reviewedUserId': widget.peerId,
                              'reviewedUserName': widget.peerName,
                              'matchedSkills': widget.matchedSkills,
                              'rating': selectedRating,
                              'review': reviewText,
                              'createdAt': FieldValue.serverTimestamp(),
                            });
                          } catch (_) {
                            // Continue smoothly if offline or rules restrict writes.
                          }

                          if (!dialogContext.mounted) return;
                          Navigator.pop(dialogContext);

                          if (!mounted) return;
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Thanks! Rated ${widget.peerName} $selectedRating/5 stars.',
                              ),
                              backgroundColor: Colors.green.shade700,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          Navigator.pop(this.context);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amberAccent,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : const Text(
                          'Submit Review',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            );
          },
        );
      },
    );

    reviewController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String skillsLabel =
        widget.matchedSkills.isNotEmpty
            ? widget.matchedSkills.join(', ')
            : 'Skill Swap';
    final bool isExpired = _secondsRemaining <= 0;
    final String qrPayload =
        'TRUEQER_SWAP|cycle=$_tokenCycle|ttl=$_secondsRemaining|from=${widget.currentUserName}|to=${widget.peerName}(${widget.peerId})|radius=${widget.radiusMiles}mi|skills=$skillsLabel';

    return Scaffold(
      backgroundColor: const Color(0xFF0D111A),
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.amberAccent),
        title: const Text(
          'Start Skill Swap (QR)',
          style: TextStyle(
            color: Colors.amberAccent,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF161B2E),
              Color(0xFF261A24),
              Color(0xFF3B201A),
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Accepted status badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.greenAccent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.greenAccent),
                  ),
                  child: Text(
                    '${widget.peerName} Accepted Your Match',
                    style: const TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // 60-second security countdown pill
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isExpired
                          ? Colors.redAccent
                          : _secondsRemaining <= 15
                              ? Colors.orangeAccent
                              : Colors.amberAccent,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        color: isExpired
                            ? Colors.redAccent
                            : _secondsRemaining <= 15
                                ? Colors.orangeAccent
                                : Colors.amberAccent,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isExpired
                            ? 'Security QR Expired (0s)'
                            : 'Security Code Expires in: ${_secondsRemaining}s',
                        style: TextStyle(
                          color: isExpired
                              ? Colors.redAccent
                              : Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // QR code card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.amberAccent.withValues(alpha: 0.25),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Opacity(
                        opacity: isExpired ? 0.25 : 1.0,
                        child: QrImageView(
                          data: qrPayload,
                          version: QrVersions.auto,
                          size: 200,
                          backgroundColor: Colors.white,
                        ),
                      ),
                      if (isExpired) ...[
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          onPressed: _regenerateQrCode,
                          icon: const Icon(Icons.refresh, color: Colors.black),
                          label: const Text(
                            'Regenerate 60s Code',
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amberAccent,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Approximate location & radius map card
                _buildApproximateRadiusMapCard(),
                const SizedBox(height: 16),

                // Swap summary card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(18),
                    border:
                        Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Swap Partner: ${widget.peerName}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Matched Skills: $skillsLabel',
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Search Radius: ${widget.radiusMiles} miles (Approximate Zone)',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Done button opens 5-star rating & review popup
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _showRatingAndReviewDialog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amberAccent,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Done',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildApproximateRadiusMapCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Approximate Swap Area',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.amberAccent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${widget.radiusMiles} mi radius',
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 170,
              width: double.infinity,
              child: CustomPaint(
                painter: _RadiusZoneMapPainter(
                  radiusMiles: widget.radiusMiles,
                ),
                child: Stack(
                  children: [
                    const Positioned(
                      top: 10,
                      left: 12,
                      child: Text(
                        'Approximate area only (exact address hidden)',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.location_on,
                            color: Colors.amberAccent,
                            size: 28,
                          ),
                          Text(
                            'You',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 54,
                      top: 48,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.person_pin_circle,
                            color: Colors.greenAccent,
                            size: 24,
                          ),
                          Text(
                            widget.peerName.split(' ').first,
                            style: const TextStyle(
                              color: Colors.greenAccent,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RadiusZoneMapPainter extends CustomPainter {
  final int radiusMiles;

  const _RadiusZoneMapPainter({required this.radiusMiles});

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFF101827);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Subtle map grid streets
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1;

    const step = 28.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final center = Offset(size.width / 2, size.height / 2);
    // Scale radius circle smoothly for 5, 10, and 15 miles.
    final maxAllowedRadius = math.min(size.width, size.height) * 0.44;
    final scaledRadius =
        ((radiusMiles / 15.0) * maxAllowedRadius).clamp(36.0, maxAllowedRadius);

    final fillPaint = Paint()
      ..color = Colors.amberAccent.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = Colors.amberAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawCircle(center, scaledRadius, fillPaint);
    canvas.drawCircle(center, scaledRadius, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _RadiusZoneMapPainter oldDelegate) {
    return oldDelegate.radiusMiles != radiusMiles;
  }
}