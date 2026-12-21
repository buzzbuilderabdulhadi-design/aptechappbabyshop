import "dart:math";
import "package:flutter/material.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../models/address.dart";
import "../../models/cart_item.dart";
import "../../models/payment_preference.dart";
import "../../services/auth_service.dart";
import "../../services/cart_service.dart";
import "../../services/order_service.dart";
import "../../services/user_service.dart";
import "../../widgets/common_widgets.dart";
import "../profile/address_book_screen.dart";
import "../profile/payment_methods_screen.dart";
import "order_success_screen.dart";

class CheckoutScreen extends StatefulWidget {
  final AuthService? authService;
  final CartService? cartService;
  final UserService? userService;
  final OrderService? orderService;
  final String? userId;
  const CheckoutScreen({super.key, this.authService, this.cartService, this.userService, this.orderService, this.userId});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  AuthService? _auth;
  late CartService _cart;
  late UserService _userService;
  late OrderService _orderService;
  String? _uid;

  @override
  void initState() {
    super.initState();
    _auth = widget.authService ?? (widget.userId == null ? AuthService() : null);
    _uid = widget.userId ?? _auth?.auth.currentUser?.uid;
    _cart = widget.cartService ?? CartService();
    _userService = widget.userService ?? UserService();
    _orderService = widget.orderService ?? OrderService();
  }

  @override
  void didUpdateWidget(covariant CheckoutScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.authService != oldWidget.authService) {
      _auth = widget.authService ?? _auth;
    }
    if (widget.userId != oldWidget.userId || widget.authService != oldWidget.authService) {
      _uid = widget.userId ?? _auth?.auth.currentUser?.uid;
    }
    if (widget.cartService != oldWidget.cartService && widget.cartService != null) {
      _cart = widget.cartService!;
    }
    if (widget.userService != oldWidget.userService && widget.userService != null) {
      _userService = widget.userService!;
    }
    if (widget.orderService != oldWidget.orderService && widget.orderService != null) {
      _orderService = widget.orderService!;
    }
  }

  Address? _selectedAddress;
  PaymentPreference? _selectedPayment;
  String _paymentMethod = 'Cash on Delivery';
  bool _placing = false;
  String? _inFlightOrderId;

  String _newOrderId() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final rand = Random().nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return 'ord_${now}_$rand';
  }

  Future<void> _placeOrder(List<CartItem> items) async {
    final uid = _uid;
    if (uid == null) return;
    if (_placing) return;
    if (_selectedAddress == null) {
      showAppSnackBar(context, "Please select a delivery address.", error: true);
      return;
    }
    if (items.isEmpty) {
      showAppSnackBar(context, "Your cart is empty.", error: true);
      return;
    }
    for (final item in items) {
      if (item.quantity > item.stock) {
        showAppSnackBar(context, "${item.name} exceeds available stock.", error: true);
        return;
      }
      if (item.quantity < 1) {
        showAppSnackBar(context, "Invalid quantity for ${item.name}.", error: true);
        return;
      }
    }

    final confirmed = await confirmDialog(context,
        title: "Confirm order",
        message: "Place this order using $_paymentMethod? (Dummy payment processing only)",
        confirmLabel: "Place order");
    if (!confirmed) return;

    setState(() => _placing = true);
    try {
      await Future.delayed(const Duration(milliseconds: 900));
      if (_paymentMethod.contains("Dummy Card") && (_selectedPayment?.last4 == "0000")) {
        throw Exception("Dummy payment failed. Please try another method.");
      }

      _inFlightOrderId ??= _newOrderId();
      final user = await _auth?.getCurrentAppUser();
      final orderId = await _orderService.placeOrder(
        uid: uid,
        userName: user?.name ?? _auth?.auth.currentUser?.displayName ?? 'Customer',
        userEmail: user?.email ?? _auth?.auth.currentUser?.email ?? '',
        items: items,
        address: _selectedAddress!,
        paymentMethod: _paymentMethod,
        clientOrderId: _inFlightOrderId!,
      );
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => OrderSuccessScreen(orderId: orderId)),
        (route) => route.isFirst,
      );
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString().replaceFirst("Exception: ", ""), error: true);
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = _uid;
    if (uid == null) {
      return const Scaffold(body: EmptyView(icon: Icons.lock_outline, title: "Sign in required", message: "Please sign in to checkout."));
    }
    return Scaffold(
      appBar: AppBar(title: const Text("Checkout")),
      body: StreamBuilder<List<CartItem>>(
        stream: _cart.watchCart(uid),
        builder: (context, cartSnap) {
          final items = cartSnap.data ?? [];
          final subtotal = items.fold<double>(0, (s, i) => s + i.lineTotal);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SectionCard(
                title: "Delivery address",
                action: TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddressBookScreen(selectMode: true))), child: const Text("Manage")),
                child: StreamBuilder<List<Address>>(
                  stream: _userService.watchAddresses(uid),
                  builder: (context, snap) {
                    final addresses = snap.data ?? [];
                    if (snap.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator());
                    if (addresses.isEmpty) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("No saved address. Add one to continue.", style: TextStyle(color: AppColors.muted)),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddressBookScreen())), icon: const Icon(Icons.add), label: const Text("Add address")),
                        ],
                      );
                    }
                    _selectedAddress ??= addresses.firstWhere((a) => a.isDefault, orElse: () => addresses.first);
                    if (!addresses.any((a) => a.id == _selectedAddress?.id)) {
                      _selectedAddress = addresses.first;
                    }
                    return RadioGroup<String>(
                      groupValue: _selectedAddress?.id ?? '',
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() => _selectedAddress = addresses.firstWhere((a) => a.id == v));
                      },
                      child: Column(
                        children: addresses.map((a) {
                          final selected = _selectedAddress?.id == a.id;
                          return RadioListTile<String>(
                            value: a.id,
                            contentPadding: EdgeInsets.zero,
                            title: Text(a.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: Text("${a.summary}\n${a.phone}"),
                            secondary: selected ? const Icon(Icons.check_circle, color: AppColors.primary) : null,
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: "Payment method",
                action: TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentMethodsScreen(selectMode: true))), child: const Text("Manage")),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RadioGroup<String>(
                      groupValue: _paymentMethod.startsWith("Dummy Card") ? "Dummy Card" : _paymentMethod,
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          _paymentMethod = v;
                          if (v == 'Cash on Delivery') _selectedPayment = null;
                        });
                      },
                      child: const Column(
                        children: [
                          RadioListTile<String>(
                            value: "Cash on Delivery",
                            contentPadding: EdgeInsets.zero,
                            title: Text("Cash on Delivery (Dummy)"),
                            subtitle: Text("Pay when your order is delivered."),
                          ),
                          RadioListTile<String>(
                            value: "Dummy Card",
                            contentPadding: EdgeInsets.zero,
                            title: Text("Dummy Card (Simulated)"),
                            subtitle: Text("No real payment is processed."),
                          ),
                        ],
                      ),
                    ),
                    StreamBuilder<List<PaymentPreference>>(
                      stream: _userService.watchPaymentMethods(uid),
                      builder: (context, snap) {
                        final methods = (snap.data ?? []).where((m) => m.type.toLowerCase().contains('card')).toList();
                        if (methods.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.only(left: 12, bottom: 4),
                            child: Text("No saved dummy card preferences. You can add one in Payment Methods.", style: TextStyle(color: AppColors.muted, fontSize: 12)),
                          );
                        }
                        return RadioGroup<String>(
                          groupValue: _selectedPayment?.id ?? '',
                          onChanged: (v) {
                            if (v == null) return;
                            final m = methods.firstWhere((x) => x.id == v);
                            setState(() { _selectedPayment = m; _paymentMethod = "Dummy Card (${m.display})"; });
                          },
                          child: Column(
                            children: methods.map((m) => RadioListTile<String>(
                              value: m.id,
                              contentPadding: const EdgeInsets.only(left: 24),
                              title: Text(m.label),
                              subtitle: Text(m.display),
                            )).toList(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    const Text("Note: Payment is simulated for this project. Do not enter real card details.", style: TextStyle(color: AppColors.muted, fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: "Order summary",
                child: items.isEmpty
                    ? const Text("Your cart is empty.", style: TextStyle(color: AppColors.muted))
                    : Column(
                        children: [
                          ...items.map((i) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  children: [
                                    Expanded(child: Text("${i.name} x${i.quantity}", style: const TextStyle(color: AppColors.text))),
                                    Text(formatPrice(i.lineTotal), style: const TextStyle(fontWeight: FontWeight.w500)),
                                  ],
                                ),
                              )),
                          const Divider(height: 20),
                          _row("Subtotal", formatPrice(subtotal)),
                          const SizedBox(height: 6),
                          _row("Total", formatPrice(subtotal), bold: true),
                        ],
                      ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(key: const Key("placeOrderBtn"),
                onPressed: (_placing || items.isEmpty) ? null : () => _placeOrder(items),
                child: _placing
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text("Place order • ${formatPrice(subtotal)}"),
              ),
              const SizedBox(height: 12),
            ],
          );
        },
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500, color: bold ? AppColors.text : AppColors.muted);
    return Row(children: [Text(label, style: style), const Spacer(), Text(value, style: style.copyWith(color: AppColors.text))]);
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? action;
  const _SectionCard({required this.title, required this.child, this.action});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))), ?action]),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}



