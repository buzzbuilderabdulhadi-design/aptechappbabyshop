import "dart:io";

import "package:flutter/material.dart";
import "package:image_picker/image_picker.dart";
import "../../core/constants.dart";
import "../../core/utils.dart";
import "../../models/product.dart";
import "../../services/admin_service.dart";
import "../../services/product_service.dart";
import "../../widgets/common_widgets.dart";

class AdminProductsScreen extends StatelessWidget {
  const AdminProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final service = ProductService();
    return Scaffold(
      appBar: AppBar(title: const Text("Manage products")),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminProductFormScreen())),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<List<Product>>(
        stream: service.watchProducts(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const LoadingView();
          if (snapshot.hasError) return EmptyView(icon: Icons.error_outline, title: "Couldn't load products", message: "${snapshot.error}");
          final items = snapshot.data ?? [];
          if (items.isEmpty) return const EmptyView(icon: Icons.inventory_2_outlined, title: "No products", message: "Add your first product.");
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final p = items[i];
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                child: Row(children: [
                  AppNetworkImage(url: p.imageUrl, width: 64, height: 64, borderRadius: BorderRadius.circular(10)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text("${p.category} • ${formatPrice(p.price)}", style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    const SizedBox(height: 2),
                    Text("Stock: ${p.stock}", style: TextStyle(color: p.stock > 0 ? AppColors.muted : AppColors.danger, fontSize: 12)),
                  ])),
                  IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdminProductFormScreen(product: p)))),
                  IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.danger), onPressed: () async {
                    final ok = await confirmDialog(context, title: "Delete product", message: "Delete ${p.name}? This cannot be undone.");
                    if (ok) {
                      try {
                        await AdminService().deleteProduct(p.id);
                        if (context.mounted) showAppSnackBar(context, "Product deleted.");
                      } catch (e) {
                        if (context.mounted) showAppSnackBar(context, "Failed to delete: $e", error: true);
                      }
                    }
                  }),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}

class AdminProductFormScreen extends StatefulWidget {
  final Product? product;
  const AdminProductFormScreen({super.key, this.product});

  @override
  State<AdminProductFormScreen> createState() => _AdminProductFormScreenState();
}

class _AdminProductFormScreenState extends State<AdminProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _admin = AdminService();
  late final TextEditingController _name;
  late final TextEditingController _brand;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  late final TextEditingController _imageUrl;
  late final TextEditingController _sellerId;
  late final TextEditingController _sellerName;
  String _category = AppConstants.categories.first;
  bool _featured = false;
  bool _popular = false;
  bool _saving = false;
  File? _pickedImage;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? '');
    _brand = TextEditingController(text: p?.brand ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _price = TextEditingController(text: p?.price.toStringAsFixed(2) ?? '');
    _stock = TextEditingController(text: p?.stock.toString() ?? '0');
    _imageUrl = TextEditingController(text: p?.imageUrl ?? '');
    _sellerId = TextEditingController(text: p?.sellerId ?? 'default_seller');
    _sellerName = TextEditingController(text: p?.sellerName ?? 'BabyShopHub Seller');
    _category = p?.category ?? AppConstants.categories.first;
    _featured = p?.featured ?? false;
    _popular = p?.isPopular ?? false;
  }

  @override
  void dispose() {
    _name.dispose(); _brand.dispose(); _description.dispose(); _price.dispose(); _stock.dispose(); _imageUrl.dispose(); _sellerId.dispose(); _sellerName.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1600);
    if (picked != null) setState(() => _pickedImage = File(picked.path));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final data = {
        "name": _name.text.trim(),
        "brand": _brand.text.trim(),
        "description": _description.text.trim(),
        "price": double.parse(_price.text.trim()),
        "stock": int.parse(_stock.text.trim()),
        "category": _category,
        "imageUrl": _imageUrl.text.trim(),
        "sellerId": _sellerId.text.trim(),
        "sellerName": _sellerName.text.trim(),
        "featured": _featured,
        "isPopular": _popular,
      };
      await _admin.saveProduct(existing: widget.product, data: data, imageFile: _pickedImage);
      if (mounted) { showAppSnackBar(context, "Product saved."); Navigator.pop(context); }
    } catch (e) {
      if (mounted) showAppSnackBar(context, "Failed to save product: $e", error: true);
    } finally { if (mounted) setState(() => _saving = false); }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.product != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? "Edit product" : "Add product")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                  child: _pickedImage != null
                      ? ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.file(_pickedImage!, fit: BoxFit.cover))
                      : (_imageUrl.text.trim().isNotEmpty
                          ? ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.network(_imageUrl.text.trim(), fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => const _ImagePlaceholder()))
                          : const _ImagePlaceholder()),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(onPressed: _pickImage, icon: const Icon(Icons.upload_outlined), label: const Text("Upload product image")),
              const SizedBox(height: 12),
              TextFormField(controller: _name, decoration: const InputDecoration(labelText: "Product name"), validator: (v) => v == null || v.trim().isEmpty ? "Name is required." : null),
              const SizedBox(height: 12),
              TextFormField(controller: _brand, decoration: const InputDecoration(labelText: "Brand"), validator: (v) => v == null || v.trim().isEmpty ? "Brand is required." : null),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(initialValue: _category, decoration: const InputDecoration(labelText: "Category"), items: AppConstants.categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(), onChanged: (v) => setState(() => _category = v ?? _category)),
              const SizedBox(height: 12),
              TextFormField(controller: _price, decoration: const InputDecoration(labelText: "Price"), keyboardType: const TextInputType.numberWithOptions(decimal: true), validator: (v) { final n = double.tryParse((v ?? '').trim()); if (n == null || n < 0) return "Enter a valid price."; return null; }),
              const SizedBox(height: 12),
              TextFormField(controller: _stock, decoration: const InputDecoration(labelText: "Stock quantity"), keyboardType: TextInputType.number, validator: (v) { final n = int.tryParse((v ?? '').trim()); if (n == null || n < 0) return "Enter a valid stock quantity."; return null; }),
              const SizedBox(height: 12),
              TextFormField(controller: _description, decoration: const InputDecoration(labelText: "Description", alignLabelWithHint: true), maxLines: 4, validator: (v) => v == null || v.trim().isEmpty ? "Description is required." : null),
              const SizedBox(height: 12),
              TextFormField(controller: _sellerName, decoration: const InputDecoration(labelText: "Seller name"), validator: (v) => v == null || v.trim().isEmpty ? "Seller name is required." : null),
              const SizedBox(height: 12),
              TextFormField(controller: _sellerId, decoration: const InputDecoration(labelText: "Seller ID (used for seller ratings)"), validator: (v) => v == null || v.trim().isEmpty ? "Seller ID is required." : null),
              const SizedBox(height: 12),
              TextFormField(controller: _imageUrl, decoration: const InputDecoration(labelText: "Image URL (optional if uploading)"), onChanged: (_) => setState(() {})),
              SwitchListTile(value: _featured, onChanged: (v) => setState(() => _featured = v), title: const Text("Featured product"), contentPadding: EdgeInsets.zero),
              SwitchListTile(value: _popular, onChanged: (v) => setState(() => _popular = v), title: const Text("Popular product"), contentPadding: EdgeInsets.zero),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _saving ? null : _save, child: _saving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(isEdit ? "Save changes" : "Add product")),
              const SizedBox(height: 20),
            ]),
          ),
        ],
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();
  @override
  Widget build(BuildContext context) {
    return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.add_photo_alternate_outlined, size: 34, color: AppColors.muted), SizedBox(height: 8), Text("Tap to upload product image", style: TextStyle(color: AppColors.muted))]));
  }
}



