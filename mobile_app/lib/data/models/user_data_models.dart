class LoanComparisonEntry {
  const LoanComparisonEntry({
    required this.bankName,
    required this.bankCategory,
    required this.annualRate,
    required this.monthlyEmi,
    required this.totalInterest,
    required this.officialWebsite,
    this.loanApplicationUrl,
    required this.isPreferable,
  });

  final String bankName;
  final String bankCategory;
  final double annualRate;
  final double monthlyEmi;
  final double totalInterest;
  final String officialWebsite;
  final String? loanApplicationUrl;
  final bool isPreferable;
}

class SavedBankRecord {
  const SavedBankRecord({
    this.id,
    required this.bankName,
    required this.category,
    required this.officialWebsite,
    this.state,
    this.district,
    required this.createdAt,
  });

  final String? id;
  final String bankName;
  final String category;
  final String officialWebsite;
  final String? state;
  final String? district;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'bank_name': bankName,
        'category': category,
        'official_website': officialWebsite,
        'state': state,
        'district': district,
        'created_at': createdAt.toIso8601String(),
      };

  factory SavedBankRecord.fromJson(Map<String, dynamic> json) =>
      SavedBankRecord(
        id: json['id']?.toString(),
        bankName: json['bank_name']?.toString() ?? '',
        category: json['category']?.toString() ?? 'public',
        officialWebsite: json['official_website']?.toString() ?? '',
        state: json['state']?.toString(),
        district: json['district']?.toString(),
        createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
            DateTime.now(),
      );
}

class EmiHistoryRecord {
  const EmiHistoryRecord({
    this.id,
    this.bankName,
    required this.loanType,
    required this.principalAmount,
    required this.annualInterestRate,
    required this.tenureMonths,
    required this.monthlyEmi,
    required this.totalInterest,
    required this.totalRepayment,
    required this.createdAt,
  });

  final String? id;
  final String? bankName;
  final String loanType;
  final double principalAmount;
  final double annualInterestRate;
  final int tenureMonths;
  final double monthlyEmi;
  final double totalInterest;
  final double totalRepayment;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'bank_name': bankName,
        'loan_type': loanType,
        'principal_amount': principalAmount,
        'annual_interest_rate': annualInterestRate,
        'tenure_months': tenureMonths,
        'monthly_emi': monthlyEmi,
        'total_interest': totalInterest,
        'total_repayment': totalRepayment,
        'created_at': createdAt.toIso8601String(),
      };

  factory EmiHistoryRecord.fromJson(Map<String, dynamic> json) =>
      EmiHistoryRecord(
        id: json['id']?.toString(),
        bankName: json['bank_name']?.toString(),
        loanType: json['loan_type']?.toString() ?? 'Loan',
        principalAmount: (json['principal_amount'] as num?)?.toDouble() ?? 0,
        annualInterestRate:
            (json['annual_interest_rate'] as num?)?.toDouble() ?? 0,
        tenureMonths: (json['tenure_months'] as num?)?.toInt() ?? 0,
        monthlyEmi: (json['monthly_emi'] as num?)?.toDouble() ?? 0,
        totalInterest: (json['total_interest'] as num?)?.toDouble() ?? 0,
        totalRepayment: (json['total_repayment'] as num?)?.toDouble() ?? 0,
        createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
            DateTime.now(),
      );
}

class SavedComparisonRecord {
  const SavedComparisonRecord({
    this.id,
    required this.loanType,
    this.state,
    this.district,
    required this.loanAmount,
    required this.tenureMonths,
    required this.preferredBankName,
    required this.lowestRate,
    required this.estimatedEmi,
    required this.createdAt,
  });

  final String? id;
  final String loanType;
  final String? state;
  final String? district;
  final double loanAmount;
  final int tenureMonths;
  final String preferredBankName;
  final double lowestRate;
  final double estimatedEmi;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'loan_type': loanType,
        'state': state,
        'district': district,
        'loan_amount': loanAmount,
        'tenure_months': tenureMonths,
        'preferred_bank_name': preferredBankName,
        'lowest_rate': lowestRate,
        'estimated_emi': estimatedEmi,
        'created_at': createdAt.toIso8601String(),
      };

  factory SavedComparisonRecord.fromJson(Map<String, dynamic> json) =>
      SavedComparisonRecord(
        id: json['id']?.toString(),
        loanType: json['loan_type']?.toString() ?? 'Loan',
        state: json['state']?.toString(),
        district: json['district']?.toString(),
        loanAmount: (json['loan_amount'] as num?)?.toDouble() ?? 0,
        tenureMonths: (json['tenure_months'] as num?)?.toInt() ?? 0,
        preferredBankName: json['preferred_bank_name']?.toString() ?? '',
        lowestRate: (json['lowest_rate'] as num?)?.toDouble() ?? 0,
        estimatedEmi: (json['estimated_emi'] as num?)?.toDouble() ?? 0,
        createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
            DateTime.now(),
      );
}

class ApplicationHistoryRecord {
  const ApplicationHistoryRecord({
    this.id,
    required this.bankName,
    required this.bankCategory,
    required this.loanType,
    required this.portalUrl,
    required this.isDirectProductUrl,
    this.indicativeRate,
    this.state,
    this.district,
    required this.createdAt,
  });

  final String? id;
  final String bankName;
  final String bankCategory;
  final String loanType;
  final String portalUrl;
  final bool isDirectProductUrl;
  final double? indicativeRate;
  final String? state;
  final String? district;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'bank_name': bankName,
        'bank_category': bankCategory,
        'loan_type': loanType,
        'portal_url': portalUrl,
        'is_direct_product_url': isDirectProductUrl,
        'indicative_rate': indicativeRate,
        'state': state,
        'district': district,
        'redirect_status': 'redirected_to_official_bank',
        'created_at': createdAt.toIso8601String(),
      };

  factory ApplicationHistoryRecord.fromJson(Map<String, dynamic> json) =>
      ApplicationHistoryRecord(
        id: json['id']?.toString(),
        bankName: json['bank_name']?.toString() ?? '',
        bankCategory: json['bank_category']?.toString() ?? 'public',
        loanType: json['loan_type']?.toString() ?? 'Loan',
        portalUrl: json['portal_url']?.toString() ?? '',
        isDirectProductUrl: json['is_direct_product_url'] == true,
        indicativeRate: (json['indicative_rate'] as num?)?.toDouble(),
        state: json['state']?.toString(),
        district: json['district']?.toString(),
        createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
            DateTime.now(),
      );
}

class UserProfileModel {
  const UserProfileModel({
    required this.userId,
    this.fullName,
    this.email,
    this.phone,
    this.preferredRegion,
    this.preferredState,
    this.preferredDistrict,
    this.age,
    this.employmentType,
    this.monthlyIncome,
    this.existingEmiObligations,
    this.analyticsOptIn = true,
  });

  final String userId;
  final String? fullName;
  final String? email;
  final String? phone;
  final String? preferredRegion;
  final String? preferredState;
  final String? preferredDistrict;
  final int? age;
  final String? employmentType;
  final double? monthlyIncome;
  final double? existingEmiObligations;
  final bool analyticsOptIn;

  Map<String, dynamic> toUpsertJson() => {
        'user_id': userId,
        'full_name': fullName,
        'phone': phone,
        'preferred_region': preferredRegion,
        'preferred_state': preferredState,
        'preferred_district': preferredDistrict,
        'age': age,
        'employment_type': employmentType,
        'monthly_income': monthlyIncome,
        'existing_emi_obligations': existingEmiObligations,
        'analytics_opt_in': analyticsOptIn,
      };

  factory UserProfileModel.fromJson(Map<String, dynamic> json, {String? email}) =>
      UserProfileModel(
        userId: json['user_id']?.toString() ?? '',
        fullName: json['full_name']?.toString(),
        email: email,
        phone: json['phone']?.toString(),
        preferredRegion: json['preferred_region']?.toString(),
        preferredState: json['preferred_state']?.toString(),
        preferredDistrict: json['preferred_district']?.toString(),
        age: (json['age'] as num?)?.toInt(),
        employmentType: json['employment_type']?.toString(),
        monthlyIncome: (json['monthly_income'] as num?)?.toDouble(),
        existingEmiObligations:
            (json['existing_emi_obligations'] as num?)?.toDouble(),
        analyticsOptIn: json['analytics_opt_in'] != false,
      );
}
