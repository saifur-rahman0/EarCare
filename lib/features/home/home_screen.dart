import 'package:flutter/material.dart';
import 'package:ear_care_app/core/models/clinical_models.dart';
import 'package:ear_care_app/core/services/session_scope.dart';
import 'package:ear_care_app/core/theme/app_theme.dart';
import 'package:ear_care_app/features/hearing/hearing_hub_screen.dart';
import 'package:ear_care_app/features/otoscopy/otoscopy_screen.dart';
import 'package:ear_care_app/features/report/report_screen.dart';
import 'package:ear_care_app/features/home/widgets/animated_ear_diagram.dart';
import 'package:ear_care_app/features/home/widgets/sound_physics_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  EarAnatomyZone _selectedZone = EarAnatomyZone.tympanicMembrane;
  double _previewHz = 1000;
  double _previewDb = 45;

  static const List<Map<String, String>> _pathologies = [
    {
      'name': 'Acute Otitis Media',
      'urgency': 'Urgent',
      'summary': 'Erythematous, bulging eardrum with purulent middle-ear effusion; often causes 15–35 dB conductive attenuation.',
    },
    {
      'name': 'Cerumen Impaction',
      'urgency': 'Routine',
      'summary': 'Partial or full earwax occlusion blocking canal acoustics; typically yields reversible 15–40 dB conductive loss.',
    },
    {
      'name': 'Chronic Otitis Media',
      'urgency': 'Specialist ENT',
      'summary': 'Persistent perforation or ossicular retraction; risks 20–50+ dB conductive/mixed hearing impairment.',
    },
    {
      'name': 'Myringosclerosis',
      'urgency': 'Observation',
      'summary': 'Chalky calcified plaques stiffening the tympanic fibrous layer; check high-frequency sensitivity via PTA & EHF.',
    },
    {
      'name': 'Normal',
      'urgency': 'Healthy',
      'summary': 'Translucent pearly-gray tympanic membrane with crisp cone of light; baseline hearing screening still verifies inner ear.',
    },
  ];

  void _openBackendSettings(BuildContext context, ClinicalSession session) {
    final controller = TextEditingController(text: session.backendUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('AI Backend & Patient Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'FastAPI Server URL',
                hintText: ClinicalSession.railwayBackendUrl,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ActionChip(
                  label: const Text('Railway Cloud'),
                  onPressed: () =>
                      controller.text = ClinicalSession.railwayBackendUrl,
                ),
                ActionChip(
                  label: const Text('Localhost'),
                  onPressed: () => controller.text = 'http://127.0.0.1:8000',
                ),
                ActionChip(
                  label: const Text('Android Emulator'),
                  onPressed: () => controller.text = 'http://10.0.2.2:8000',
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Default uses your Railway cloud endpoint. Switch to Localhost or LAN IP when running backend/run_server.ps1 locally.',
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              session.updateBackendUrl(controller.text);
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.hearing_rounded, color: AppTheme.teal, size: 26),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'EarCare Clinical',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          if (session.hasAnyOtoscopic || session.hasAnyHearing)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ReportScreen()),
                  );
                },
                icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                label: const Text('Report'),
              ),
            ),
          IconButton(
            tooltip: 'Server & Settings',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _openBackendSettings(context, session),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Primary Two-Button Action Banner
                  _buildPrimaryTestButtons(context, isWide),
                  const SizedBox(height: 18),

                  // Animated Ear Anatomy + Sound Physics
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 6,
                          child: AnimatedEarDiagram(
                            selectedZone: _selectedZone,
                            onZoneSelected: (z) => setState(() => _selectedZone = z),
                            previewFrequencyHz: _previewHz,
                            previewLevelDb: _previewDb,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 5,
                          child: SoundPhysicsCard(
                            frequencyHz: _previewHz,
                            levelDb: _previewDb,
                            onFrequencyChanged: (v) => setState(() => _previewHz = v),
                            onLevelChanged: (v) => setState(() => _previewDb = v),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    AnimatedEarDiagram(
                      selectedZone: _selectedZone,
                      onZoneSelected: (z) => setState(() => _selectedZone = z),
                      previewFrequencyHz: _previewHz,
                      previewLevelDb: _previewDb,
                    ),
                    const SizedBox(height: 14),
                    SoundPhysicsCard(
                      frequencyHz: _previewHz,
                      levelDb: _previewDb,
                      onFrequencyChanged: (v) => setState(() => _previewHz = v),
                      onLevelChanged: (v) => setState(() => _previewDb = v),
                    ),
                  ],

                  const SizedBox(height: 22),
                  const Text(
                    'Otoscopic Pathology Reference (5 Clinical Classes)',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'AI models inspect tympanic membrane morphology before recommending targeted headset audiometry.',
                    style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                  ),
                  const SizedBox(height: 12),

                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 900
                          ? 3
                          : (constraints.maxWidth >= 600 ? 2 : 1);
                      final itemWidth =
                          (constraints.maxWidth - (cols - 1) * 12) / cols;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: _pathologies.map((p) {
                          final urgency = p['urgency']!;
                          final color = AppTheme.urgencyColor(urgency);
                          return SizedBox(
                            width: itemWidth,
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            p['name']!,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14.5,
                                              color: AppTheme.navy,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: color.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            urgency,
                                            style: TextStyle(
                                              color: color,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      p['summary']!,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textMuted,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryTestButtons(BuildContext context, bool isWide) {
    final otoscopyCard = _ActionHeroCard(
      icon: Icons.biotech_rounded,
      accentColor: AppTheme.teal,
      title: 'Otoscopic Ear Disease Test',
      subtitle:
          'Analyze Left & Right eardrum photos with ResNet-50, EfficientNet-B0 & DenseNet-121 Ensemble + Grad-CAM.',
      buttonLabel: 'Start Otoscopic Test',
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const OtoscopyScreen()),
        );
      },
    );

    final hearingCard = _ActionHeroCard(
      icon: Icons.headphones_rounded,
      accentColor: AppTheme.navy,
      title: 'Headset Hearing & Audiometry',
      subtitle:
          'Conduct 7 scientific Left & Right tests (PTA, Hughson-Westlake, DIN, SIN, EHF, Pitch) & generate PDF audiograph.',
      buttonLabel: 'Start Hearing Test',
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const HearingHubScreen()),
        );
      },
    );

    if (isWide) {
      return Row(
        children: [
          Expanded(child: otoscopyCard),
          const SizedBox(width: 14),
          Expanded(child: hearingCard),
        ],
      );
    }
    return Column(
      children: [
        otoscopyCard,
        const SizedBox(height: 12),
        hearingCard,
      ],
    );
  }
}

class _ActionHeroCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onPressed;

  const _ActionHeroCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: accentColor, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.navy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: accentColor),
                onPressed: onPressed,
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(buttonLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
