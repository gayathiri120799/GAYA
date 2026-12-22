import '../../core/constants/seed_data.dart';

class BankModel {
  const BankModel({
    this.id,
    required this.name,
    required this.category,
    required this.officialWebsite,
    this.loanApplicationUrl,
    this.description,
    this.state,
    this.headquarters,
    this.customerCare,
    this.rates = const {},
    this.isFeatured = false,
  });

  final String? id;
  final String name;
  final String category; // 'public' | 'private' | 'rrb'
  final String officialWebsite;
  final String? loanApplicationUrl;
  final String? description;
  final String? state;
  final String? headquarters;
  final String? customerCare;
  final Map<String, double> rates;
  final bool isFeatured;

  String get categoryLabel {
    switch (category) {
      case 'public':
        return 'Public Sector Bank';
      case 'private':
        return 'Private Sector Bank';
      case 'rrb':
        return 'Regional Rural Bank';
      default:
        return 'Bank';
    }
  }

  double rateForLoan(String loanType) {
    if (rates.containsKey(loanType)) return rates[loanType]!;
    final personal = rates['Personal'] ?? 10.50;
    if (loanType == 'Medical') return personal + 0.50;
    if (loanType == 'Travel') return personal + 0.75;
    return personal;
  }

  factory BankModel.fromSeed(SeedBank seed) => BankModel(
        name: seed.name,
        category: seed.category,
        officialWebsite: seed.officialWebsite,
        state: seed.state,
        rates: seed.rates,
        loanApplicationUrl:
            BankBridgeSeedData.officialLoanApplicationLinks[seed.name]?['default'],
      );

  factory BankModel.fromSupabaseBank(Map<String, dynamic> json) {
    final personal = (json['rate_personal'] as num?)?.toDouble() ?? 10.50;
    return BankModel(
      id: json['id']?.toString(),
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'public',
      officialWebsite: json['official_website']?.toString() ?? '',
      loanApplicationUrl: json['loan_application_url']?.toString(),
      description: json['description']?.toString(),
      headquarters: json['headquarters']?.toString(),
      customerCare: json['customer_care']?.toString(),
      isFeatured: json['is_featured'] == true,
      rates: {
        'Home': (json['rate_home'] as num?)?.toDouble() ?? 7.50,
        'Personal': personal,
        'Education': (json['rate_education'] as num?)?.toDouble() ?? 8.00,
        'Agriculture': (json['rate_agriculture'] as num?)?.toDouble() ?? 8.00,
        'Vehicle': (json['rate_vehicle'] as num?)?.toDouble() ?? 8.50,
        'Business': (json['rate_business'] as num?)?.toDouble() ?? 10.50,
        'Gold': (json['rate_gold'] as num?)?.toDouble() ?? 9.00,
        'Medical': personal + 0.50,
        'Travel': personal + 0.75,
      },
    );
  }

  factory BankModel.fromSupabaseRrb(Map<String, dynamic> json) {
    final personal = (json['rate_personal'] as num?)?.toDouble() ?? 10.50;
    return BankModel(
      id: json['id']?.toString(),
      name: json['name']?.toString() ?? '',
      category: 'rrb',
      officialWebsite: json['official_website']?.toString() ?? '',
      state: json['state']?.toString(),
      rates: {
        'Home': (json['rate_home'] as num?)?.toDouble() ?? 7.50,
        'Personal': personal,
        'Education': (json['rate_education'] as num?)?.toDouble() ?? 8.00,
        'Agriculture': (json['rate_agriculture'] as num?)?.toDouble() ?? 8.00,
        'Vehicle': (json['rate_vehicle'] as num?)?.toDouble() ?? 8.50,
        'Business': (json['rate_business'] as num?)?.toDouble() ?? 10.00,
        'Gold': (json['rate_gold'] as num?)?.toDouble() ?? 9.00,
        'Medical': personal + 0.50,
        'Travel': personal + 0.75,
      },
    );
  }
}

class BankBranchModel {
  const BankBranchModel({
    required this.bankName,
    required this.branchName,
    required this.state,
    required this.district,
    this.ifscCode,
    this.address,
    this.phone,
    this.branchType = 'main',
  });

  final String bankName;
  final String branchName;
  final String state;
  final String district;
  final String? ifscCode;
  final String? address;
  final String? phone;
  final String branchType;

  factory BankBranchModel.fromJson(Map<String, dynamic> json) => BankBranchModel(
        bankName: json['bank_name']?.toString() ?? '',
        branchName: json['branch_name']?.toString() ?? '',
        state: json['state']?.toString() ?? '',
        district: json['district']?.toString() ?? '',
        ifscCode: json['ifsc_code']?.toString(),
        address: json['address']?.toString(),
        phone: json['phone']?.toString(),
        branchType: json['branch_type']?.toString() ?? 'main',
      );
}
