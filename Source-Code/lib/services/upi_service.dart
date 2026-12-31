enum TransactionStatus { success, pending, failed, cancelled, unknown }

class UpiPaymentRequest {
  const UpiPaymentRequest({
    required this.payeeVpa,
    required this.payeeName,
    required this.amount,
    this.note = 'PayVoice payment',
  });

  final String payeeVpa;
  final String payeeName;
  final double amount;
  final String note;

  /// Builds a standard NPCI UPI intent URI for handoff to an authorized UPI app.
  /// Sensitive authentication (such as UPI PIN entry) always stays inside the
  /// user's authorized UPI app and never inside PayVoice.
  Uri toUpiUri() {
    return Uri(
      scheme: 'upi',
      host: 'pay',
      queryParameters: {
        'pa': payeeVpa,
        'pn': payeeName,
        'am': amount.toStringAsFixed(2),
        'cu': 'INR',
        'tn': note,
      },
    );
  }
}

class UpiPaymentResult {
  const UpiPaymentResult({
    required this.status,
    required this.providerVerified,
    required this.isMock,
    required this.message,
    this.referenceId,
  });

  final TransactionStatus status;
  final bool providerVerified;
  final bool isMock;
  final String message;
  final String? referenceId;

  /// Returns a safe, honest announcement that never reports a fake success.
  String toSpokenMessage() {
    if (isMock || !providerVerified) {
      return 'No verified payment result was received from the provider. '
          'Please check your UPI app before retrying.';
    }
    switch (status) {
      case TransactionStatus.success:
        return 'Payment verified as successful.';
      case TransactionStatus.pending:
        return 'Payment is pending. Please wait for provider confirmation.';
      case TransactionStatus.failed:
        return 'Payment failed. No money was sent.';
      case TransactionStatus.cancelled:
        return 'Payment was cancelled.';
      case TransactionStatus.unknown:
        return 'Payment status is unknown. Please check your UPI app.';
    }
  }
}

class UpiService {
  /// Kept true until an authorized UPI provider or app handoff is approved
  /// and configured for production use.
  static const bool useMockMode = true;

  Future<UpiPaymentResult> initiatePayment(UpiPaymentRequest request) async {
    if (useMockMode) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      final ref = 'MOCK-${DateTime.now().millisecondsSinceEpoch}';
      return UpiPaymentResult(
        status: TransactionStatus.unknown,
        providerVerified: false,
        isMock: true,
        referenceId: ref,
        message: 'DEMO / MOCK MODE: Payment handoff simulated for '
            '₹${request.amount.toStringAsFixed(2)} to ${request.payeeVpa} '
            '(Ref: $ref). Not verified by a real payment provider.',
      );
    }

    final uri = request.toUpiUri();
    return UpiPaymentResult(
      status: TransactionStatus.unknown,
      providerVerified: false,
      isMock: false,
      message: 'Live UPI handoff not yet enabled. Prepared URI: $uri',
    );
  }
}
