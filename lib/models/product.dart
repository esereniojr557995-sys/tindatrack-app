class Product {
  String id, name;
  double price;
  int stock, minStock;
  String? imageUrl; // photo uploaded to Cloudinary (optional)

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    this.minStock = 5,
    this.imageUrl,
  });

  bool get low => stock <= minStock;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'price': price,
        'stock': stock,
        'min': minStock,
        if (imageUrl != null) 'image_url': imageUrl,
      };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'],
        name: j['name'],
        price: (j['price'] as num).toDouble(),
        stock: j['stock'],
        minStock: j['min'],
        imageUrl: j['image_url'] as String?,
      );
}