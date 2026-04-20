import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/stripe_config.dart';

class StripeService {
  static const Map<String, String> _testTokens = {
    '4242424242424242': 'tok_visa',
    '4000000034576934': 'tok_visa_debit',
    '5555555555554444': 'tok_mastercard',
    '5200828282828210': 'tok_visa_mastercard_debit',
    '4000000000000001': 'tok_visa_chargeDeclined',
    '4000000000009995': 'tok_chargeDeclinedInsuficientFunds'
  };

  static Future<Map<String, dynamic>> processPayment({
    required double amount,
    required String cardNumber,
    required String expMonth,
    required String expYear,
    required String cvc,
  }) async {
    final amountInCentavos = (amount * 100).round().toString();
    final cleanCard = cardNumber.replaceAll(' ', '');
    final token = _testTokens[cleanCard];

    if (token == null) {
      return {
        'success': false,
        'error': 'Unknown test card. Use 4242424242424242 (success)',
      };
    }

    try {
      final response = await http.post(
        Uri.parse('${StripConfig.apiUrl}/payment_intents'),
        headers: {
          'Authorization': 'Bearer ${StripConfig.secretKey}',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'amount': amountInCentavos,
          'currency': 'php',
          'payment_method_types[]': 'card',
          'payment_method_data[type]': 'card',
          'payment_method_data[card][token]': token,
          'confirm': 'true',
          'return_url': 'https://example.com/return',
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (data['status'] == 'succeeded') {
          return {
            'success': true,
            'data': data,
          };
        } else {
          return {
            'success': false,
            'error': 'Payment status: ${data['status']}',
            'data': data,
          };
        }
      } else {
        return {
          'success': false,
          'error': data['error']?['message'] ?? 'Payment failed with status: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': 'Connection error: ${e.toString()}',
      };
    }
  }
}
