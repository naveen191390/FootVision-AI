
import 'package:flutter/material.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  static const Color background = Color(0xFF06130E);
  static const Color card = Color(0xFF10231A);
  static const Color green = Color(0xFF16E58A);
  static const Color muted = Color(0xFF91A69A);

  bool showPerformance = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        title: const Text(
          'Insights & Analytics',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Performance Insights',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'Understand player performance through data.',
              style: TextStyle(color: muted, fontSize: 13),
            ),

            const SizedBox(height: 22),

            // PERFORMANCE / COMPARISON TABS
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: tabButton(
                      'Performance',
                      showPerformance,
                      () => setState(() {
                        showPerformance = true;
                      }),
                    ),
                  ),
                  Expanded(
                    child: tabButton(
                      'Comparison',
                      !showPerformance,
                      () => setState(() {
                        showPerformance = false;
                      }),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            if (showPerformance) ...[
              // PERFORMANCE STATISTICS
              const Text(
                'Performance Overview',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: metricCard(
                      '0 px',
                      'Avg Movement',
                      Icons.speed,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: metricCard(
                      '0',
                      'Avg Detections',
                      Icons.groups_outlined,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              // MOVEMENT DISTRIBUTION
              const Text(
                'Movement Distribution',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 14),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Center(
                      child: SizedBox(
                        height: 130,
                        width: 130,
                        child: CircularProgressIndicator(
                          value: 0,
                          strokeWidth: 13,
                          backgroundColor: Color(0xFF294536),
                          valueColor:
                              AlwaysStoppedAnimation<Color>(green),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    distributionRow('High movement', '0%', green),
                    const SizedBox(height: 14),
                    distributionRow(
                      'Medium movement',
                      '0%',
                      Colors.tealAccent,
                    ),
                    const SizedBox(height: 14),
                    distributionRow(
                      'Low movement',
                      '0%',
                      Colors.blueGrey,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Movement data will appear after match analysis.',
                      style: TextStyle(
                        color: muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // TOP PLAYERS
              const Text(
                'Top 5 Most Active Players',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Column(
                  children: [
                    SizedBox(height: 10),
                    Icon(
                      Icons.bar_chart,
                      size: 45,
                      color: green,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Player performance data unavailable',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 7),
                    Text(
                      'Analyse a match to see player movement rankings.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // COMPARISON SECTION
              const Text(
                'Player Comparison',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 14),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.compare_arrows,
                      color: green,
                      size: 55,
                    ),
                    SizedBox(height: 15),
                    Text(
                      'No Players to Compare',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Player comparison will become available after analysing match videos.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: muted,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget tabButton(
    String title,
    bool selected,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? green : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? Colors.black : muted,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget metricCard(
    String value,
    String title,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: green, size: 24),
          const SizedBox(height: 13),
          Text(
            value,
            style: const TextStyle(
              color: green,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget distributionRow(
    String title,
    String percentage,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          height: 9,
          width: 9,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ),
        Text(
          percentage,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
