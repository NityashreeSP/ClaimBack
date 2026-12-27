const mongoose = require("mongoose");

const warrantySchema = new mongoose.Schema(
    {
        user: {
            type: mongoose.Schema.Types.ObjectId,
            ref: "User",
            required: true,
            index: true
        },
        product: {
            type: mongoose.Schema.Types.ObjectId,
            ref: "Product",
            required: true,
            unique: true, // One warranty record per product
            index: true
        },
        hasWarranty: {
            type: Boolean,
            default: true
        },
        warrantyType: {
            type: String,
            enum: ["manufacturer", "seller", "extended", "none"],
            default: "manufacturer"
        },
        providerName: {
            type: String,
            trim: true,
            default: "" // e.g., "Sony India", "Reliance ResQ"
        },
        providerContact: {
            type: String,
            trim: true,
            default: "" // Phone, email, or website
        },
        startDate: {
            type: Date,
            default: null
        },
        durationMonths: {
            type: Number,
            min: [0, "Duration cannot be negative"],
            default: 0
        },
        expiryDate: {
            type: Date,
            default: null // Auto-calculated by backend
        },
        terms: {
            type: String,
            trim: true,
            default: ""
        },
        warrantyDocument: {
            type: mongoose.Schema.Types.ObjectId,
            ref: "Document",
            default: null // Optional link to an uploaded warranty card PDF/image
        }
    },
    {
        timestamps: true
    }
);

const Warranty = mongoose.model("Warranty", warrantySchema);

module.exports = Warranty;