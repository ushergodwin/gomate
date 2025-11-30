import 'package:flutter/material.dart';
import 'package:gomate/config/theme.dart';
import 'package:gomate/models/models.dart';
import 'package:intl/intl.dart';

class PaymentMethodSheet extends StatelessWidget {
  final Function(String) onMethodSelected;
  final bool isLoading;
  final Wallet? wallet;
  final double tripAmount;

  const PaymentMethodSheet({
    super.key,
    required this.onMethodSelected,
    this.isLoading = false,
    this.wallet,
    this.tripAmount = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Handle bar at top
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),

                    // Title
                    const Text(
                      "Choose Payment Method",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryOrange,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Select how you'd like to pay for this trip",
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),

                    // Payment Options
                    // Wallet option - only show if wallet exists
                    if (wallet != null) ...[
                      _PaymentOption(
                        icon: Icons.account_balance_wallet,
                        title: "Wallet",
                        subtitle: wallet!.balance >= tripAmount
                            ? "Balance: ${NumberFormat.currency(symbol: 'UGX ', decimalDigits: 0).format(wallet!.balance)}"
                            : "Insufficient balance. Needed: ${NumberFormat.currency(symbol: 'UGX ', decimalDigits: 0).format(tripAmount)}",
                        color: AppTheme.primaryOrange,
                        onTap: () => onMethodSelected("wallet"),
                        isEnabled: !isLoading && wallet!.balance >= tripAmount,
                        showWarning: wallet!.balance < tripAmount,
                      ),
                      const Divider(height: 1),
                    ],
                    _PaymentOption(
                      icon: Icons.money,
                      title: "Cash",
                      subtitle: "Pay with cash after the trip",
                      color: AppTheme.primaryOrange,
                      onTap: () => onMethodSelected("cash"),
                      isEnabled: !isLoading,
                    ),
                    const Divider(height: 1),
                    _PaymentOption(
                      icon: Icons.phone_android,
                      title: "Airtel Money",
                      subtitle: "Pay using Airtel Money",
                      color: AppTheme.primaryOrange,
                      onTap: () => onMethodSelected("airtel_money"),
                      isEnabled: !isLoading,
                    ),
                    const Divider(height: 1),
                    _PaymentOption(
                      icon: Icons.account_balance_wallet,
                      title: "MTN MoMo",
                      subtitle: "Pay using MTN Mobile Money",
                      color: AppTheme.primaryOrange,
                      onTap: () => onMethodSelected("mtn_momo"),
                      isEnabled: !isLoading,
                    ),
                    // Add bottom padding to prevent content from being cut off
                    SizedBox(height: MediaQuery.of(context).viewInsets.bottom > 0 ? 16 : 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (isLoading)
          Container(
            color: Colors.white.withOpacity(0.8),
            child: const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppTheme.primaryOrange),
                  ),
                  SizedBox(height: 16),
                  Text(
                    "Creating request...",
                    style: TextStyle(
                      color: AppTheme.primaryOrange,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _PaymentOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  final bool isEnabled;
  final bool showWarning;

  const _PaymentOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
    this.isEnabled = true,
    this.showWarning = false,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isEnabled ? 1.0 : 0.5,
      child: InkWell(
        onTap: isEnabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryOrange,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: showWarning ? Colors.red[700] : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
