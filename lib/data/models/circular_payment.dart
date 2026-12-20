/// How parents pay. Cash at the Bursar's office is turned off with `noCash`.
class CircularPayment {
  final bool schoolPay;
  final bool noCash;
  final String bankName;
  final String accountName;
  final String accountNumber;

  const CircularPayment({
    this.schoolPay = true,
    this.noCash = true,
    this.bankName = '',
    this.accountName = '',
    this.accountNumber = '',
  });

  factory CircularPayment.fromMap(Map<String, dynamic> map) => CircularPayment(
        schoolPay: map['schoolPay'] as bool? ?? false,
        noCash: map['noCash'] as bool? ?? false,
        bankName: map['bankName'] as String? ?? '',
        accountName: map['accountName'] as String? ?? '',
        accountNumber: map['accountNumber'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {
        'schoolPay': schoolPay,
        'noCash': noCash,
        'bankName': bankName,
        'accountName': accountName,
        'accountNumber': accountNumber,
      };
}
