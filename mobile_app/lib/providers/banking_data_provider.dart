import 'package:flutter/foundation.dart';
import '../core/constants/seed_data.dart';
import '../core/services/analytics_service.dart';
import '../core/services/url_launcher_service.dart';
import '../core/utils/financial_math.dart';
import '../data/models/bank_model.dart';
import '../data/models/user_data_models.dart';
import '../data/repositories/bank_repository.dart';
import '../data/repositories/user_data_repository.dart';

class BankingDataProvider extends ChangeNotifier {
  BankingDataProvider({
    required BankRepository bankRepository,
    required UserDataRepository userDataRepository,
  })  : _bankRepository = bankRepository,
        _userDataRepository = userDataRepository;

  final BankRepository _bankRepository;
  final UserDataRepository _userDataRepository;

  List<BankModel> _mainBanks = [];
  List<BankModel> _allRrbs = [];
  List<SavedBankRecord> _savedBanks = [];
  List<EmiHistoryRecord> _emiHistory = [];
  List<SavedComparisonRecord> _comparisons = [];
  List<ApplicationHistoryRecord> _applicationHistory = [];

  bool _loading = false;
  bool _fromSupabase = false;
  String? _error;

  // Selected flow context
  BankModel? _selectedBank;
  String _selectedLoanType = 'Home';

  List<BankModel> get mainBanks => _mainBanks;
  List<BankModel> get publicBanks =>
      _mainBanks.where((b) => b.category == 'public').toList();
  List<BankModel> get privateBanks =>
      _mainBanks.where((b) => b.category == 'private').toList();
  List<BankModel> get allRrbs => _allRrbs;

  List<SavedBankRecord> get savedBanks => _savedBanks;
  List<EmiHistoryRecord> get emiHistory => _emiHistory;
  List<SavedComparisonRecord> get comparisons => _comparisons;
  List<ApplicationHistoryRecord> get applicationHistory => _applicationHistory;

  bool get isLoading => _loading;
  bool get isFromSupabase => _fromSupabase;
  String? get error => _error;
  BankModel? get selectedBank => _selectedBank;
  String get selectedLoanType => _selectedLoanType;

  List<BankModel> rrbsForState(String state) {
    final matches = _allRrbs.where((b) => b.state == state).toList();
    return matches;
  }

  List<BankModel> banksByCategory(String category, String state) {
    switch (category) {
      case 'public':
        return publicBanks;
      case 'private':
        return privateBanks;
      case 'rrb':
        return rrbsForState(state);
      default:
        return _mainBanks;
    }
  }

  bool isBankSaved(String bankName) =>
      _savedBanks.any((s) => s.bankName == bankName);

  Future<void> initializeCatalog({String? userId}) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final mainResult = await _bankRepository.fetchMainBanks();
      final rrbResult = await _bankRepository.fetchRrbs();
      _mainBanks = mainResult.banks;
      _allRrbs = rrbResult.rrbs;
      _fromSupabase = mainResult.fromSupabase || rrbResult.fromSupabase;
      await loadUserHistory(userId);
    } catch (e) {
      _error = 'Unable to load bank catalogue: $e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadUserHistory(String? userId) async {
    _savedBanks = await _userDataRepository.loadSavedBanks(userId);
    _emiHistory = await _userDataRepository.loadEmiHistory(userId);
    _comparisons = await _userDataRepository.loadComparisons(userId);
    _applicationHistory =
        await _userDataRepository.loadApplicationHistory(userId);
    notifyListeners();
  }

  void selectBank(BankModel bank) {
    _selectedBank = bank;
    notifyListeners();
  }

  void selectLoanType(String loanType) {
    _selectedLoanType = loanType;
    notifyListeners();
  }

  Future<List<BankBranchModel>> loadBranches({
    required String bankName,
    String? state,
    String? district,
  }) =>
      _bankRepository.fetchBranches(
        bankName: bankName,
        state: state,
        district: district,
      );

  /// Builds ranked comparison list across all public/private banks (and optionally selected RRB).
  List<LoanComparisonEntry> compareRates({
    required String loanType,
    required double loanAmount,
    required int tenureMonths,
    String? state,
  }) {
    final pool = <BankModel>[
      ..._mainBanks,
      if (state != null) ...rrbsForState(state),
    ];

    final sorted = pool
        .map((bank) {
          final rate = bank.rateForLoan(loanType);
          final emi = FinancialMath.calculateMonthlyEmi(
            principal: loanAmount,
            annualRatePercent: rate,
            tenureMonths: tenureMonths,
          );
          final totalInterest = (emi * tenureMonths) - loanAmount;
          return (
            bank: bank,
            rate: rate,
            emi: emi,
            totalInterest: totalInterest < 0 ? 0.0 : totalInterest,
          );
        })
        .toList()
      ..sort((a, b) => a.rate.compareTo(b.rate));

    final lowestRate = sorted.isNotEmpty ? sorted.first.rate : 0.0;

    return sorted
        .map(
          (item) => LoanComparisonEntry(
            bankName: item.bank.name,
            bankCategory: item.bank.category,
            annualRate: item.rate,
            monthlyEmi: item.emi,
            totalInterest: item.totalInterest,
            officialWebsite: item.bank.officialWebsite,
            loanApplicationUrl: item.bank.loanApplicationUrl,
            isPreferable: (item.rate - lowestRate).abs() < 0.0001,
          ),
        )
        .toList();
  }

  BankModel? lowestRateBank(String loanType) {
    if (_mainBanks.isEmpty) return null;
    final copy = [..._mainBanks]
      ..sort((a, b) => a.rateForLoan(loanType).compareTo(b.rateForLoan(loanType)));
    return copy.first;
  }

  double loanMaxAmount(String loanType) =>
      BankBridgeSeedData.loanCategories[loanType]?.maxAmount ?? 2500000;

  Future<void> toggleSavedBank({
    required String? userId,
    required BankModel bank,
    String? state,
    String? district,
  }) async {
    _savedBanks = await _userDataRepository.toggleSavedBank(
      userId: userId,
      record: SavedBankRecord(
        bankName: bank.name,
        category: bank.category,
        officialWebsite: bank.officialWebsite,
        state: state,
        district: district,
        createdAt: DateTime.now(),
      ),
      current: _savedBanks,
    );
    notifyListeners();
  }

  Future<void> saveEmiCalculation({
    required String? userId,
    String? bankName,
    required String loanType,
    required EmiCalculationSummary summary,
  }) async {
    final record = EmiHistoryRecord(
      bankName: bankName,
      loanType: loanType,
      principalAmount: summary.principal,
      annualInterestRate: summary.annualRate,
      tenureMonths: summary.tenureMonths,
      monthlyEmi: summary.monthlyEmi,
      totalInterest: summary.totalInterest,
      totalRepayment: summary.totalRepayment,
      createdAt: DateTime.now(),
    );
    _emiHistory = await _userDataRepository.addEmiHistory(
      userId: userId,
      record: record,
      current: _emiHistory,
      firstPaymentDate: summary.firstPaymentDate,
      lastPaymentDate: summary.lastPaymentDate,
    );
    await AnalyticsService.instance.trackEmiCalculated(
      loanType: loanType,
      tenureMonths: summary.tenureMonths,
      annualRate: summary.annualRate,
    );
    notifyListeners();
  }

  Future<void> saveComparison({
    required String? userId,
    required String loanType,
    String? state,
    String? district,
    required double loanAmount,
    required int tenureMonths,
    required List<LoanComparisonEntry> entries,
  }) async {
    if (entries.isEmpty) return;
    final best = entries.first;
    final record = SavedComparisonRecord(
      loanType: loanType,
      state: state,
      district: district,
      loanAmount: loanAmount,
      tenureMonths: tenureMonths,
      preferredBankName: best.bankName,
      lowestRate: best.annualRate,
      estimatedEmi: best.monthlyEmi,
      createdAt: DateTime.now(),
    );
    _comparisons = await _userDataRepository.addComparison(
      userId: userId,
      record: record,
      current: _comparisons,
      comparedBanks: entries
          .take(5)
          .map((e) => {
                'bank_name': e.bankName,
                'rate': e.annualRate,
                'emi': e.monthlyEmi,
              })
          .toList(),
    );
    await AnalyticsService.instance.trackLoanComparison(
      loanType: loanType,
      lowestRate: best.annualRate,
      preferredBank: best.bankName,
    );
    notifyListeners();
  }

  Future<bool> openOfficialPortal({
    required String? userId,
    required String bankName,
    required String bankCategory,
    required String officialWebsite,
    String? loanApplicationUrl,
    required String loanType,
    double? indicativeRate,
    String? state,
    String? district,
  }) async {
    final resolved = UrlLauncherService.resolveLoanPortal(
      bankName: bankName,
      officialWebsite: officialWebsite,
      loanType: loanType,
      dbLoanApplicationUrl: loanApplicationUrl,
    );
    final launched = await UrlLauncherService.openSecureHttps(resolved.url);
    if (launched) {
      final record = ApplicationHistoryRecord(
        bankName: bankName,
        bankCategory: bankCategory,
        loanType: loanType,
        portalUrl: resolved.url,
        isDirectProductUrl: resolved.isDirectProductUrl,
        indicativeRate: indicativeRate,
        state: state,
        district: district,
        createdAt: DateTime.now(),
      );
      _applicationHistory = await _userDataRepository.addApplicationHistory(
        userId: userId,
        record: record,
        current: _applicationHistory,
      );
      await AnalyticsService.instance.trackApplicationPortalClick(
        bankName: bankName,
        loanType: loanType,
        isDirectPortal: resolved.isDirectProductUrl,
      );
      notifyListeners();
    }
    return launched;
  }
}
