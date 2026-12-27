const mongoose = require("mongoose");

const productSchema = new mongoose.Schema(
    {
        user: {
            type: mongoose.Schema.Types.ObjectId,
            ref: "User",
            required: true,
            index: true // Makes finding a user's products much faster
        },

        productName: {
            type: String,
            required: [true, "Product name is required"],
            trim: true
        },

        brand: {
            type: String,
            trim: true,
            default: ""
        },

        category: {
            type: String,
            required: [true, "Category is required"],
            trim: true
        },

        purchaseType: {
            type: String,
            enum: ["online", "offline"],
            required: [true, "Purchase type must be online or offline"]
        },

        sellerName: {
            type: String,
            required: [true, "Seller or shop name is required"],
            trim: true
        },

        shopLocation: {
            type: String,
            trim: true,
            default: "" // Useful for offline purchases
        },

        orderId: {
            type: String,
            trim: true,
            default: "" // Order ID (online) or Bill/Receipt No. (offline)
        },

        purchaseDate: {
            type: Date,
            required: [true, "Purchase date is required"]
        },

        deliveryDate: {
            type: Date,
            default: null // Mainly for online purchases
        },

        price: {
            type: Number,
            required: [true, "Price is required"],
            min: [0, "Price cannot be negative"]
        },

        productImage: {
            type: String,
            default: null // We'll populate this in Module 4 (Documents/Uploads)
        },

        notes: {
            type: String,
            trim: true,
            default: ""
        }
    },
    {
        timestamps: true
    }
);

const Product = mongoose.model("Product", productSchema);

module.exports = Product;