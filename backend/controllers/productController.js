const Product = require("../models/Product");
const Document = require("../models/Document");
const ReturnPolicy = require("../models/ReturnPolicy");
const Warranty = require("../models/Warranty");
const Claim = require("../models/Claim");
const Payment = require("../models/Payment");

// 1. Add a new product
const createProduct = async (req, res) => {
    try {
        const {
            productName,
            brand,
            category,
            purchaseType,
            sellerName,
            shopLocation,
            orderId,
            purchaseDate,
            deliveryDate,
            price,
            notes
        } = req.body;

        // Basic validation
        if (!productName || !category || !purchaseType || !sellerName || !purchaseDate || price === undefined) {
            return res.status(400).json({
                success: false,
                message: "Please provide all required product fields"
            });
        }

        // Prevent delivery date from being before purchase date
        if (deliveryDate && new Date(deliveryDate) < new Date(purchaseDate)) {
            return res.status(400).json({
                success: false,
                message: "Delivery date cannot be before purchase date"
            });
        }

        const product = await Product.create({
            user: req.user._id, // Always attach the logged-in user's ID
            productName,
            brand,
            category,
            purchaseType,
            sellerName,
            shopLocation,
            orderId,
            purchaseDate,
            deliveryDate: deliveryDate || null,
            price,
            notes
        });

        return res.status(201).json({
            success: true,
            message: "Product added successfully",
            product
        });
    } catch (error) {
        if (error.name === "ValidationError") {
            return res.status(400).json({
                success: false,
                message: error.message
            });
        }

        console.error("Create product error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to add product"
        });
    }
};

// 2. Get all products for the logged-in user (with search & filters)
const getProducts = async (req, res) => {
    try {
        const { search, category, purchaseType, sort } = req.query;

        // Always filter by logged-in user so users only see their own products
        const filter = { user: req.user._id };

        if (category) {
            filter.category = category;
        }

        if (purchaseType) {
            filter.purchaseType = purchaseType;
        }

        if (search) {
            filter.$or = [
                { productName: { $regex: search, $options: "i" } },
                { brand: { $regex: search, $options: "i" } },
                { sellerName: { $regex: search, $options: "i" } }
            ];
        }

        // Sorting: newest purchase by default
        let sortOption = { purchaseDate: -1 };
        if (sort === "oldest") sortOption = { purchaseDate: 1 };
        if (sort === "price_high") sortOption = { price: -1 };
        if (sort === "price_low") sortOption = { price: 1 };

        const products = await Product.find(filter).sort(sortOption);

        return res.status(200).json({
            success: true,
            count: products.length,
            products
        });
    } catch (error) {
        console.error("Get products error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to fetch products"
        });
    }
};

// 3. Get a single product by ID
const getProductById = async (req, res) => {
    try {
        const product = await Product.findOne({
            _id: req.params.id,
            user: req.user._id
        });

        if (!product) {
            return res.status(404).json({
                success: false,
                message: "Product not found"
            });
        }

        return res.status(200).json({
            success: true,
            product
        });
    } catch (error) {
        // Handles invalid MongoDB ObjectId formats cleanly
        if (error.name === "CastError") {
            return res.status(400).json({
                success: false,
                message: "Invalid product ID"
            });
        }

        console.error("Get product error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to fetch product"
        });
    }
};

// 4. Update a product
const updateProduct = async (req, res) => {
    try {
        const product = await Product.findOne({
            _id: req.params.id,
            user: req.user._id
        });

        if (!product) {
            return res.status(404).json({
                success: false,
                message: "Product not found"
            });
        }

        // Only update fields that are allowed
        const allowedFields = [
            "productName",
            "brand",
            "category",
            "purchaseType",
            "sellerName",
            "shopLocation",
            "orderId",
            "purchaseDate",
            "deliveryDate",
            "price",
            "notes"
        ];

        allowedFields.forEach((field) => {
            if (req.body[field] !== undefined) {
                product[field] = req.body[field];
            }
        });

        if (product.deliveryDate && new Date(product.deliveryDate) < new Date(product.purchaseDate)) {
            return res.status(400).json({
                success: false,
                message: "Delivery date cannot be before purchase date"
            });
        }

        await product.save();

        return res.status(200).json({
            success: true,
            message: "Product updated successfully",
            product
        });
    } catch (error) {
        if (error.name === "CastError") {
            return res.status(400).json({
                success: false,
                message: "Invalid product ID"
            });
        }

        console.error("Update product error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to update product"
        });
    }
};

// 5. Delete a product
const deleteProduct = async (req, res) => {
    try {
        const product = await Product.findOneAndDelete({
            _id: req.params.id,
            user: req.user._id
        });

        if (!product) {
            return res.status(404).json({
                success: false,
                message: "Product not found"
            });
        }

        // Cascade delete all records linked to this product
        await Promise.all([
            Document.deleteMany({ product: product._id, user: req.user._id }),
            ReturnPolicy.deleteMany({ product: product._id, user: req.user._id }),
            Warranty.deleteMany({ product: product._id, user: req.user._id }),
            Claim.deleteMany({ product: product._id, user: req.user._id }),
            Payment.deleteMany({ product: product._id, user: req.user._id })
        ]);

        return res.status(200).json({
            success: true,
            message: "Product and all associated records deleted successfully"
        });
    } catch (error) {
        if (error.name === "CastError") {
            return res.status(400).json({
                success: false,
                message: "Invalid product ID"
            });
        }

        console.error("Delete product error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to delete product"
        });
    }
};

module.exports = {
    createProduct,
    getProducts,
    getProductById,
    updateProduct,
    deleteProduct
};