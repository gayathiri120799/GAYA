import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const navy = Color(0xFF12366F);
const orange = Color(0xFFFF7900);
const green = Color(0xFF16833B);
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000',
);

void main() {
  runApp(const BankBridgeApp());
}

class BankBridgeApp extends StatelessWidget {
  const BankBridgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bank Bridge India',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: navy),
        scaffoldBackgroundColor: const Color(0xFFF4F7FB),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: navy,
          centerTitle: true,
          elevation: 1,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String apiStatus = 'Checking backend connection...';
  List<dynamic> loanProducts = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadBackend();
  }

  Future<void> loadBackend() async {
    try {
      final health = await http
          .get(Uri.parse('$apiBaseUrl/api/v1/health'))
          .timeout(const Duration(seconds: 10));
      if (health.statusCode != 200) {
        throw Exception('Backend returned ${health.statusCode}');
      }

      final loans = await http
          .get(Uri.parse('$apiBaseUrl/api/v1/loan-products'))
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;
      setState(() {
        apiStatus = 'Backend connected';
        loanProducts = loans.statusCode == 200
            ? (jsonDecode(loans.body) as List<dynamic>)
            : [];
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        apiStatus = 'Backend not connected yet';
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'BANK BRIDGE INDIA',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: loadBackend,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: navy,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.account_balance, color: Colors.white, size: 42),
                  SizedBox(height: 14),
                  Text(
                    'Connecting Every Bank, Empowering Every Indian',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Explore banks, compare loan information and plan repayments.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Card(
              child: ListTile(
                leading: Icon(
                  apiStatus == 'Backend connected'
                      ? Icons.cloud_done
                      : Icons.cloud_off,
                  color: apiStatus == 'Backend connected' ? green : orange,
                ),
                title: const Text('Backend status'),
                subtitle: Text(apiStatus),
                trailing: IconButton(
                  tooltip: 'Retry',
                  onPressed: loadBackend,
                  icon: const Icon(Icons.refresh),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Explore Bank Bridge India',
              style: TextStyle(
                color: navy,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            _FeatureTile(
              icon: Icons.account_balance,
              title: 'Find Banks',
              subtitle: 'Public sector, private and regional rural banks',
              onTap: () => _showInfo(context, 'Bank directory is being connected to the API.'),
            ),
            _FeatureTile(
              icon: Icons.compare_arrows,
              title: 'Compare Loan Rates',
              subtitle: 'Compare displayed rates and their sources',
              onTap: () => _showInfo(context, 'Loan rate comparison is the next integration step.'),
            ),
            _FeatureTile(
              icon: Icons.calculate,
              title: 'EMI Calculator',
              subtitle: 'Plan monthly repayments and payment dates',
              onTap: () => _showInfo(context, 'The EMI calculator will be added in the next app milestone.'),
            ),
            const SizedBox(height: 18),
            const Text(
              'Loan products from backend',
              style: TextStyle(
                color: navy,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (loading)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (loanProducts.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No loan products returned yet. Add products to the database after backend setup.'),
                ),
              )
            else
              ...loanProducts.map(
                (item) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.payments, color: orange),
                    title: Text(item['name']?.toString() ?? 'Loan'),
                    subtitle: Text(item['description']?.toString() ?? ''),
                  ),
                ),
              ),
            const SizedBox(height: 18),
            const Text(
              'Security reminder: Never share your net-banking password, card PIN or OTP with Bank Bridge India. Use only official bank websites for banking transactions.',
              style: TextStyle(color: Colors.black54, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  void _showInfo(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: navy, size: 28),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
