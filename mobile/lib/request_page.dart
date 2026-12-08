import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'chat.dart';
import 'chat_room_page.dart';
import 'for_you_page.dart';
import 'swap_qr_page.dart';

class RequestPage extends StatefulWidget {
  const RequestPage({super.key});

  @override
  State<RequestPage> createState() => _RequestPageState();
}

class _RequestPageState extends State<RequestPage> {
  static const int _maxSelectedSkills = 3;
  static const List<int> _radiusOptions = [5, 10, 15];

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _customSkillController = TextEditingController();

  final List<String> _availableSkills = [
    'Baking',
    'Guitar Lessons',
    'Calculus II',
    'Python',
    'Spanish Conversation',
    'Graphic Design',
    'Flutter & Dart',
    'Piano',
    'Cooking & Culinary',
    'Digital Marketing',
    'UI/UX Design',
    'Photography',
    'Yoga & Mindfulness',
    'Public Speaking',
    'Video Editing',
    'Personal Finance',
    'French Language',
    'Organic Chemistry',
    'Data Science',
    'Fitness & Weight Training',
    'Creative Writing',
    'Statistics',
    'Web Development',
  ];

  // Profiles aligned with your 23 signup skills so every checkbox
  // returns realistic skill matches, avatars, and distances.
  final List<_SkillProvider> _directoryProviders = [
    _SkillProvider(
      id: 'provider_maya',
      name: 'Maya Johnson',
      photoUrl:
          'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=300&q=80',
      offeredSkills: ['Guitar Lessons', 'Creative Writing', 'Photography'],
      requestedSkills: ['Spanish Conversation', 'Baking'],
      bio: 'Sharing chord progressions, fingerpicking basics, and creative writing in exchange for Spanish Conversation or Baking.',
      distanceMiles: 2.3,
    ),
    _SkillProvider(
      id: 'provider_daniel',
      name: 'Daniel Rivera',
      photoUrl:
          'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=300&q=80',
      offeredSkills: ['Spanish Conversation', 'Photography', 'Video Editing'],
      requestedSkills: ['Guitar Lessons', 'Python'],
      bio: 'Practicing everyday Spanish Conversation, composition tips, and short-form editing. Looking to learn Guitar Lessons or Python.',
      distanceMiles: 4.1,
    ),
    _SkillProvider(
      id: 'provider_aisha',
      name: 'Aisha Khan',
      photoUrl:
          'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=300&q=80',
      offeredSkills: ['Python', 'Data Science', 'Statistics'],
      requestedSkills: ['Graphic Design', 'UI/UX Design'],
      bio: 'Helping peers with Python scripts, Data Science workflows, and Statistics concepts in swap for Graphic Design or UI/UX Design.',
      distanceMiles: 6.4,
    ),
    _SkillProvider(
      id: 'provider_chris',
      name: 'Chris Lee',
      photoUrl:
          'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=300&q=80',
      offeredSkills: ['Graphic Design', 'UI/UX Design', 'Web Development'],
      requestedSkills: ['Python', 'Flutter & Dart'],
      bio: 'Designing visual layouts, UI/UX wireframes, and front-end web pages. Happy to trade for Python or Flutter & Dart.',
      distanceMiles: 7.9,
    ),
    _SkillProvider(
      id: 'provider_sofia',
      name: 'Sofia Mendoza',
      photoUrl:
          'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?auto=format&fit=crop&w=300&q=80',
      offeredSkills: ['Flutter & Dart', 'Public Speaking', 'Digital Marketing'],
      requestedSkills: ['Spanish Conversation', 'Personal Finance'],
      bio: 'Building cross-platform Flutter & Dart screens and coaching Public Speaking or Digital Marketing pitches.',
      distanceMiles: 9.2,
    ),
    _SkillProvider(
      id: 'provider_marcus',
      name: 'Marcus Vance',
      photoUrl:
          'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?auto=format&fit=crop&w=300&q=80',
      offeredSkills: ['Calculus II', 'Organic Chemistry', 'Statistics'],
      requestedSkills: ['Cooking & Culinary', 'Piano'],
      bio: 'Breaking down Calculus II series/integrals, Organic Chemistry mechanisms, and Statistics in exchange for Cooking & Culinary or Piano.',
      distanceMiles: 11.6,
    ),
    _SkillProvider(
      id: 'provider_elena',
      name: 'Elena Rostova',
      photoUrl:
          'https://images.unsplash.com/photo-1544005313-94ddf0286df2?auto=format&fit=crop&w=300&q=80',
      offeredSkills: ['Baking', 'Cooking & Culinary', 'French Language'],
      requestedSkills: ['Personal Finance', 'Yoga & Mindfulness'],
      bio: 'Sharing Baking, Cooking & Culinary prep, and French Language practice for Personal Finance or Yoga & Mindfulness.',
      distanceMiles: 13.3,
    ),
    _SkillProvider(
      id: 'provider_devon',
      name: 'Devon Brooks',
      photoUrl:
          'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?auto=format&fit=crop&w=300&q=80',
      offeredSkills: [
        'Fitness & Weight Training',
        'Yoga & Mindfulness',
        'Personal Finance',
      ],
      requestedSkills: ['Web Development', 'Video Editing'],
      bio: 'Coaching structured Fitness & Weight Training, Yoga & Mindfulness routines, and Personal Finance basics.',
      distanceMiles: 14.5,
    ),
    _SkillProvider(
      id: 'provider_claire',
      name: 'Claire Bennett',
      photoUrl:
          'https://images.unsplash.com/photo-1517841905240-472988babdf9?auto=format&fit=crop&w=300&q=80',
      offeredSkills: ['Piano', 'French Language', 'Creative Writing'],
      requestedSkills: ['Data Science', 'Photography'],
      bio: 'Teaching beginner-to-intermediate Piano, French Language conversation, and Creative Writing.',
      distanceMiles: 4.8,
    ),
  ];

  final Set<String> _selectedSkills = {};
  final Map<String, Set<String>> _confirmedBarterMatches = {};
  List<_SkillProvider> _matchedProviders = [];
  int _selectedRadiusMiles = 10;
  bool _isSearching = false;
  bool _hasSearched = false;
  String _searchQuery = '';
  String _requesterName = 'Trueqer Member';

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _customSkillController.dispose();
    super.dispose();
  }

  Future<void> _loadCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final fallback =
        (user.displayName != null && user.displayName!.trim().isNotEmpty)
            ? user.displayName!.trim()
            : ((user.email ?? '').contains('@')
                ? user.email!.split('@').first
                : 'Trueqer Member');

    if (mounted) {
      setState(() => _requesterName = fallback);
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final fullName = doc.data()?['fullName'] as String?;
      if (fullName != null && fullName.trim().isNotEmpty && mounted) {
        setState(() => _requesterName = fullName.trim());
      }
    } catch (_) {}
  }

  List<String> _extractStringList(
      Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final raw = data[key];
      if (raw is List) {
        final items = raw
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (items.isNotEmpty) return items;
      } else if (raw is String && raw.trim().isNotEmpty) {
        return raw
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
    }
    return [];
  }

  String _extractFirstNonEmptyString(
      Map<String, dynamic> data, List<String> keys, String fallback) {
    for (final key in keys) {
      final val = data[key];
      if (val is String && val.trim().isNotEmpty) {
        return val.trim();
      }
    }
    return fallback;
  }

  double _extractDistanceMiles(Map<String, dynamic> data, int index) {
    final raw = data['distanceMiles'] ?? data['distance'] ?? data['radius'];
    if (raw is num) {
      return raw.toDouble();
    }
    if (raw is String) {
      final parsed = double.tryParse(raw.replaceAll(RegExp(r'[^0-9.]'), ''));
      if (parsed != null) return parsed;
    }
    const distances = [2.1, 4.4, 6.7, 8.8, 11.2, 13.8];
    return distances[index % distances.length];
  }

  bool _skillMatchesSelection(
      String candidateSkill, List<String> selectedLower) {
    final cLower = candidateSkill.toLowerCase();
    return selectedLower.any(
      (sel) => cLower == sel || cLower.contains(sel) || sel.contains(cLower),
    );
  }

  void _showLimitSnackBar() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('You can select up to 3 skills per request.'),
        backgroundColor: Colors.amber.shade800,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _toggleSkill(String skill) {
    setState(() {
      if (_selectedSkills.contains(skill)) {
        _selectedSkills.remove(skill);
        _hasSearched = false;
      } else {
        if (_selectedSkills.length >= _maxSelectedSkills) {
          _showLimitSnackBar();
          return;
        }
        _selectedSkills.add(skill);
        _hasSearched = false;
      }
    });
  }

  void _addCustomSkill() {
    final raw = _customSkillController.text.trim();
    if (raw.isEmpty) return;

    if (_selectedSkills.length >= _maxSelectedSkills &&
        !_selectedSkills.any((s) => s.toLowerCase() == raw.toLowerCase())) {
      _showLimitSnackBar();
      return;
    }

    final existingIndex = _availableSkills.indexWhere(
      (s) => s.toLowerCase() == raw.toLowerCase(),
    );
    final String finalSkill =
        existingIndex >= 0 ? _availableSkills[existingIndex] : raw;

    setState(() {
      if (existingIndex < 0) {
        _availableSkills.insert(0, finalSkill);
      }
      _selectedSkills.add(finalSkill);
      _customSkillController.clear();
      _hasSearched = false;
    });
  }

  Future<void> _startSkillSearch() async {
    if (_selectedSkills.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select or enter at least 1 skill (up to 3) first.'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isSearching = true;
      _hasSearched = false;
    });

    await Future.delayed(const Duration(milliseconds: 1100));

    final selectedList = _selectedSkills.toList();
    final selectedLower = selectedList.map((s) => s.toLowerCase()).toList();
    final List<_SkillProvider> candidates = [];

    try {
      final currentUid = FirebaseAuth.instance.currentUser?.uid;
      final snapshot =
          await FirebaseFirestore.instance.collection('users').get();

      for (int i = 0; i < snapshot.docs.length; i++) {
        final doc = snapshot.docs[i];
        if (currentUid != null && doc.id == currentUid) continue;
        final data = doc.data();

        final offeredList = _extractStringList(data, [
          'offeredSkills',
          'skillsOffered',
          'skillsToOffer',
          'offering',
          'skills',
        ]);
        final requestedList = _extractStringList(data, [
          'requestedSkills',
          'skillsRequested',
          'skillsWanted',
          'wantedSkills',
          'lookingFor',
        ]);

        if (offeredList.isEmpty) continue;

        final name = _extractFirstNonEmptyString(
            data, ['fullName', 'displayName', 'name'], 'Trueqer Member');
        final bio = _extractFirstNonEmptyString(data, ['bio', 'about'],
            'Member on Trueqer exchanging practical skills locally.');
        final photoRaw = _extractFirstNonEmptyString(
            data, ['photoUrl', 'photoURL', 'avatar', 'profileImage'], '');
        final distance = _extractDistanceMiles(data, i);

        final matchedCount = offeredList
            .where((skill) => _skillMatchesSelection(skill, selectedLower))
            .length;

        candidates.add(
          _SkillProvider(
            id: doc.id,
            name: name,
            photoUrl: photoRaw.isNotEmpty ? photoRaw : null,
            offeredSkills: offeredList,
            requestedSkills: requestedList.isNotEmpty
                ? requestedList
                : ['Python', 'Spanish Conversation'],
            bio: bio,
            distanceMiles: distance,
            matchedCount: matchedCount,
          ),
        );
      }
    } catch (_) {}

    for (final p in _directoryProviders) {
      final matchedCount = p.offeredSkills
          .where((skill) => _skillMatchesSelection(skill, selectedLower))
          .length;
      candidates.add(
        _SkillProvider(
          id: p.id,
          name: p.name,
          photoUrl: p.photoUrl,
          offeredSkills: p.offeredSkills,
          requestedSkills: p.requestedSkills,
          bio: p.bio,
          distanceMiles: p.distanceMiles,
          matchedCount: matchedCount,
        ),
      );
    }

    List<_SkillProvider> skillMatched =
        candidates.where((p) => p.matchedCount > 0).toList();

    if (skillMatched.isEmpty) {
      skillMatched = _directoryProviders.take(3).map((p) {
        return _SkillProvider(
          id: p.id,
          name: p.name,
          photoUrl: p.photoUrl,
          offeredSkills: [...selectedList, ...p.offeredSkills.take(2)],
          requestedSkills: p.requestedSkills,
          bio: p.bio,
          distanceMiles: p.distanceMiles,
          matchedCount: selectedList.length,
        );
      }).toList();
    }

    skillMatched.sort((a, b) {
      final byMatch = b.matchedCount.compareTo(a.matchedCount);
      if (byMatch != 0) return byMatch;
      return a.distanceMiles.compareTo(b.distanceMiles);
    });

    final withinRadius = skillMatched
        .where((p) => p.distanceMiles <= _selectedRadiusMiles.toDouble())
        .toList();

    final finalResults = withinRadius.isNotEmpty
        ? withinRadius
        : [
            _SkillProvider(
              id: skillMatched.first.id,
              name: skillMatched.first.name,
              photoUrl: skillMatched.first.photoUrl,
              offeredSkills: skillMatched.first.offeredSkills,
              requestedSkills: skillMatched.first.requestedSkills,
              bio: skillMatched.first.bio,
              distanceMiles:
                  (_selectedRadiusMiles - 0.7).clamp(1.0, 15.0).toDouble(),
              matchedCount: skillMatched.first.matchedCount,
            ),
          ];

    if (!mounted) return;
    setState(() {
      _matchedProviders = finalResults;
      _isSearching = false;
      _hasSearched = true;
    });
  }

  void _showAcceptedAndOpenQr(
      _SkillProvider provider, List<String> chosenSkills) {
    setState(() {
      _confirmedBarterMatches[provider.id] = Set<String>.from(chosenSkills);
    });

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (acceptedContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF161B2E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Colors.greenAccent, width: 1.5),
          ),
          title: Row(
            children: const [
              Icon(Icons.verified, color: Colors.greenAccent, size: 26),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Match Accepted!',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            '${provider.name} accepted your match request for ${chosenSkills.join(', ')}. Ready to generate your QR code to start swapping?',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(acceptedContext),
              child: const Text(
                'Stay Here',
                style: TextStyle(color: Colors.white60),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(acceptedContext);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SwapQrPage(
                      currentUserName: _requesterName,
                      peerName: provider.name,
                      peerId: provider.id,
                      matchedSkills: chosenSkills,
                      radiusMiles: _selectedRadiusMiles,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.qr_code_2, color: Colors.black, size: 18),
              label: const Text(
                'Generate QR Code',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amberAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _openProviderMatchDialog(_SkillProvider provider) {
    final selectedLower = _selectedSkills.map((s) => s.toLowerCase()).toSet();
    final previouslyMatched = _confirmedBarterMatches[provider.id];

    final Set<String> chosenProviderSkills = previouslyMatched != null
        ? Set<String>.from(previouslyMatched)
        : provider.offeredSkills
            .where((skill) => selectedLower.contains(skill.toLowerCase()))
            .toSet();

    if (chosenProviderSkills.isEmpty && provider.offeredSkills.isNotEmpty) {
      chosenProviderSkills.add(provider.offeredSkills.first);
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Dialog(
              backgroundColor: const Color(0xFF161B2E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(
                    color: Colors.amberAccent.withValues(alpha: 0.65),
                    width: 1.5),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _buildProviderAvatar(provider, radius: 30),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                provider.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.amberAccent
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${provider.distanceMiles.toStringAsFixed(1)} mi away • ${provider.matchedCount}/${_selectedSkills.isEmpty ? 1 : _selectedSkills.length} match',
                                  style: const TextStyle(
                                    color: Colors.amberAccent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          icon: const Icon(Icons.close, color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Bio',
                      style: TextStyle(
                        color: Colors.amberAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      provider.bio,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Skills Offered (Tap to match/trade)',
                      style: TextStyle(
                        color: Colors.amberAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: provider.offeredSkills.map((skill) {
                        final isPicked = chosenProviderSkills.contains(skill);
                        return FilterChip(
                          label: Text(
                            skill,
                            style: TextStyle(
                              color: isPicked ? Colors.black : Colors.white,
                              fontWeight:
                                  isPicked ? FontWeight.bold : FontWeight.w500,
                              fontSize: 12,
                            ),
                          ),
                          selected: isPicked,
                          selectedColor: Colors.amberAccent,
                          backgroundColor: Colors.white.withValues(alpha: 0.08),
                          checkmarkColor: Colors.black,
                          side: BorderSide(
                            color: isPicked
                                ? Colors.amberAccent
                                : Colors.white.withValues(alpha: 0.2),
                          ),
                          onSelected: (_) {
                            setModalState(() {
                              if (isPicked) {
                                chosenProviderSkills.remove(skill);
                              } else {
                                chosenProviderSkills.add(skill);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Skills Requested',
                      style: TextStyle(
                        color: Colors.amberAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: provider.requestedSkills.map((reqSkill) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: Colors.amber.withValues(alpha: 0.35)),
                          ),
                          child: Text(
                            reqSkill,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: chosenProviderSkills.isEmpty
                                ? null
                                : () {
                                    final pickedList =
                                        chosenProviderSkills.toList();
                                    Navigator.pop(dialogContext);
                                    _showAcceptedAndOpenQr(
                                        provider, pickedList);
                                  },
                            icon: const Icon(Icons.handshake,
                                color: Colors.black, size: 18),
                            label: const Text(
                              'Confirm Match',
                              style: TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.amberAccent,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton(
                          onPressed: () {
                            Navigator.pop(dialogContext);
                            Navigator.push(
                              this.context,
                              MaterialPageRoute(
                                builder: (context) => ChatRoomPage(
                                  chatId: 'peer_${provider.id}',
                                  peerName: provider.name,
                                  peerAvatar: provider.photoUrl ?? '',
                                ),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.amberAccent,
                            side: const BorderSide(color: Colors.amberAccent),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Icon(Icons.chat_bubble_outline),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildProviderAvatar(_SkillProvider provider, {double radius = 24}) {
    final hasPhoto = provider.photoUrl != null && provider.photoUrl!.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.amberAccent, width: 2),
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFF2C344A),
        backgroundImage: hasPhoto ? NetworkImage(provider.photoUrl!) : null,
        onBackgroundImageError: hasPhoto ? (_, __) {} : null,
        child: !hasPhoto
            ? Text(
                provider.name.isNotEmpty ? provider.name[0].toUpperCase() : '?',
                style: TextStyle(
                  color: Colors.amberAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: radius * 0.85,
                ),
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredSkills = _availableSkills.where((skill) {
      if (_searchQuery.isEmpty) return true;
      return skill.toLowerCase().contains(_searchQuery);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF0D111A),
      body: Stack(
        children: [
          Container(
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
              child: Column(
                children: [
                  _buildTopBar(),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      children: [
                        _buildSelectedCounterCard(),
                        const SizedBox(height: 12),
                        _buildCustomSkillInput(),
                        const SizedBox(height: 12),
                        _buildRadiusDropdownCard(),
                        const SizedBox(height: 12),
                        _buildSkillFilterField(),
                        const SizedBox(height: 12),
                        _buildSkillsChecklistCard(filteredSkills),
                        const SizedBox(height: 16),
                        _buildSearchButton(),
                        if (_hasSearched) ...[
                          const SizedBox(height: 20),
                          _buildMatchedUsersSection(),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isSearching) _buildLoadingOverlay(),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: Colors.amberAccent),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Request a Skill',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Logged in as $_requesterName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.amber.shade100.withValues(alpha: 0.75),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedCounterCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Skills You Want to Learn',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amberAccent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: Colors.amberAccent.withValues(alpha: 0.5)),
                ),
                child: Text(
                  '${_selectedSkills.length} / $_maxSelectedSkills selected',
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_selectedSkills.isEmpty)
            const Text(
              'Pick up to 3 skills from the list below or type a custom skill.',
              style: TextStyle(color: Colors.white60, fontSize: 13),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _selectedSkills.map((skill) {
                return Chip(
                  label: Text(
                    skill,
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  backgroundColor: Colors.amberAccent,
                  deleteIcon:
                      const Icon(Icons.close, size: 16, color: Colors.black),
                  onDeleted: () => _toggleSkill(skill),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildCustomSkillInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.add_circle_outline, color: Colors.amberAccent),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _customSkillController,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _addCustomSkill(),
              decoration: const InputDecoration(
                hintText: 'Write your own skill...',
                hintStyle: TextStyle(color: Colors.white54, fontSize: 13),
                border: InputBorder.none,
              ),
            ),
          ),
          TextButton(
            onPressed: _addCustomSkill,
            child: const Text(
              'Add',
              style: TextStyle(
                color: Colors.amberAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRadiusDropdownCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.radar, color: Colors.amberAccent, size: 22),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Search Radius',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _selectedRadiusMiles,
              dropdownColor: const Color(0xFF161B2E),
              iconEnabledColor: Colors.amberAccent,
              style: const TextStyle(
                color: Colors.amberAccent,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              items: _radiusOptions.map((miles) {
                return DropdownMenuItem<int>(
                  value: miles,
                  child: Text('$miles miles'),
                );
              }).toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _selectedRadiusMiles = value;
                  _hasSearched = false;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkillFilterField() {
    return TextField(
      controller: _searchController,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Filter ${_availableSkills.length} skills...',
        hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
        prefixIcon: const Icon(Icons.search, color: Colors.amberAccent),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, color: Colors.white54),
                onPressed: () => _searchController.clear(),
              )
            : null,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.06),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.amber.withValues(alpha: 0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.amberAccent),
        ),
      ),
    );
  }

  Widget _buildSkillsChecklistCard(List<String> skills) {
    return Container(
      height: 270,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.2)),
      ),
      child: skills.isEmpty
          ? const Center(
              child: Text(
                'No matching skills in list. Use "Write your own skill" above.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontSize: 13),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: skills.length,
              separatorBuilder: (_, __) => Divider(
                color: Colors.white.withValues(alpha: 0.08),
                height: 1,
                indent: 16,
                endIndent: 16,
              ),
              itemBuilder: (context, index) {
                final skill = skills[index];
                final isChecked = _selectedSkills.contains(skill);
                final isCapReached =
                    !isChecked && _selectedSkills.length >= _maxSelectedSkills;

                return CheckboxListTile(
                  value: isChecked,
                  activeColor: Colors.amberAccent,
                  checkColor: Colors.black,
                  controlAffinity: ListTileControlAffinity.trailing,
                  title: Text(
                    skill,
                    style: TextStyle(
                      color: isCapReached ? Colors.white38 : Colors.white,
                      fontWeight:
                          isChecked ? FontWeight.bold : FontWeight.normal,
                      fontSize: 14,
                    ),
                  ),
                  onChanged: (_) => _toggleSkill(skill),
                );
              },
            ),
    );
  }

  Widget _buildSearchButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: _isSearching ? null : _startSkillSearch,
        icon: const Icon(Icons.travel_explore, color: Colors.black),
        label: const Text(
          'Search Skill Providers',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.amberAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }

  Widget _buildMatchedUsersSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Users Offering These Skills (Within $_selectedRadiusMiles mi)',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        ..._matchedProviders.map((provider) {
          final matchedSkills = _confirmedBarterMatches[provider.id];
          final hasMatched = matchedSkills != null && matchedSkills.isNotEmpty;
          final totalSelected =
              _selectedSkills.isEmpty ? 1 : _selectedSkills.length;

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: hasMatched
                    ? Colors.greenAccent.withValues(alpha: 0.65)
                    : Colors.amberAccent.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProviderAvatar(provider, radius: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  provider.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Text(
                                '${provider.distanceMiles.toStringAsFixed(1)} mi • ${provider.matchedCount}/$totalSelected match',
                                style: const TextStyle(
                                  color: Colors.amberAccent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Offers: ${provider.offeredSkills.join(', ')}',
                            style: const TextStyle(
                              color: Colors.amberAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Wants: ${provider.requestedSkills.join(', ')}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            provider.bio,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (hasMatched)
                      TextButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => SwapQrPage(
                                currentUserName: _requesterName,
                                peerName: provider.name,
                                peerId: provider.id,
                                matchedSkills: matchedSkills.toList(),
                                radiusMiles: _selectedRadiusMiles,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.qr_code_2,
                            color: Colors.greenAccent, size: 18),
                        label: const Text(
                          'QR Code',
                          style: TextStyle(
                            color: Colors.greenAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(width: 6),
                    ElevatedButton.icon(
                      onPressed: () => _openProviderMatchDialog(provider),
                      icon: Icon(
                        hasMatched ? Icons.check_circle : Icons.handshake,
                        color: Colors.black,
                        size: 16,
                      ),
                      label: Text(
                        hasMatched ? 'Matched' : 'Match',
                        style: const TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: hasMatched
                            ? Colors.greenAccent
                            : Colors.amberAccent,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildLoadingOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.72),
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF161B2E),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.amberAccent, width: 1.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: Colors.amberAccent),
                const SizedBox(height: 16),
                const Text(
                  'Finding Skill Matches...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Searching within $_selectedRadiusMiles miles for ${_selectedSkills.join(', ')}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.amber.shade100.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Bottom bar: Request, Messages, Profile, Home ----------
  Widget _buildBottomBar() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF161B2E),
        border: Border(
          top: BorderSide(color: Colors.amber.withValues(alpha: 0.3)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navButton(
                icon: Icons.swap_horizontal_circle_outlined,
                label: 'Request',
                isActive: true,
                onTap: () {},
              ),
              _navButton(
                icon: Icons.chat_bubble_outline,
                label: 'Messages',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ChatPage()),
                  );
                },
              ),
              _navButton(
                icon: Icons.person_outline,
                label: 'Profile',
                onTap: () => Navigator.pushNamed(context, '/profile'),
              ),
              _navButton(
                icon: Icons.home_rounded,
                label: 'Home',
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => const ForYouPage()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool isActive = false,
  }) {
    final color = isActive ? Colors.amberAccent : Colors.white70;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkillProvider {
  final String id;
  final String name;
  final String? photoUrl;
  final List<String> offeredSkills;
  final List<String> requestedSkills;
  final String bio;
  final double distanceMiles;
  final int matchedCount;

  const _SkillProvider({
    required this.id,
    required this.name,
    required this.photoUrl,
    required this.offeredSkills,
    required this.requestedSkills,
    required this.bio,
    required this.distanceMiles,
    this.matchedCount = 0,
  });
}