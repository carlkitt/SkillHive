import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({Key? key}) : super(key: key);

  @override
  _PaymentScreenState createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _amountController = TextEditingController();
  bool _isLoading = false;
  String? _paymentUrl;
  String? _error;

  Future<void> _payWithPayMongo() async {
    setState(() {
      _isLoading = true;
      _error = null;

      _paymentUrl = null;
    });

    final amount = int.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      setState(() {
        _isLoading = false;
        _error = "Please enter a valid amount.";
      });
      return;
    }

    // Replace with your PayMongo public key (for demo only, use backend for production)
    final paymongoSecretKey = 'sk_test_xxxxxxxxxxxxxxxxxxxxxxxx';
    final basicAuth =
        'Basic ' + base64Encode(utf8.encode('$paymongoSecretKey:'));

    final url = Uri.parse('https://api.paymongo.com/v1/links');
    final body = jsonEncode({
      "data": {
        "attributes": {
          "amount": amount * 100, // PayMongo expects amount in centavos
          "description": "Tutor Payment",
          "remarks": "Payment for session",
          "currency": "PHP",
        },
      },
    });

    try {
      final response = await http.post(
        url,
        headers: {
          "Authorization": basicAuth,
          "Content-Type": "application/json",
        },
        body: body,
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 201) {
        setState(() {
          _paymentUrl = data['data']['attributes']['checkout_url'];
        });
      } else {
        setState(() {
          _error = data['errors']?[0]?['detail'] ?? "Payment failed.";
        });
      }
    } catch (e) {
      setState(() {
        _error = "Network error: $e";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Pay Tutor'),
        backgroundColor: Colors.amber[700],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Text(
                "Enter amount to pay your tutor",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 24),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "Amount (PHP)",
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null ||
                      value.isEmpty ||
                      int.tryParse(value) == null ||
                      int.parse(value) <= 0) {
                    return "Enter a valid amount";
                  }
                  return null;
                },
              ),
              SizedBox(height: 24),
              _isLoading
                  ? CircularProgressIndicator()
                  : ElevatedButton(
                    onPressed: () {
                      if (_formKey.currentState!.validate()) {
                        _payWithPayMongo();
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber[700],
                      padding: EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 16,
                      ),
                      textStyle: TextStyle(fontSize: 18),
                    ),
                    child: Text("Pay Now"),
                  ),
              SizedBox(height: 24),
              if (_paymentUrl != null)
                Column(
                  children: [
                    Text(
                      "Payment Link:",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SelectableText(
                      _paymentUrl!,
                      style: TextStyle(color: Colors.blue),
                    ),
                    SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () {
                        // You can use url_launcher to open the link
                        // launch(_paymentUrl!);
                      },
                      child: Text("Open Payment Page"),
                    ),
                  ],
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Text(_error!, style: TextStyle(color: Colors.red)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
