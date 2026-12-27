const multer = require("multer");
const path = require("path");
const fs = require("fs");

// Make sure upload directories exist
const invoiceDir = path.join(__dirname, "../uploads/invoices");
const productDir = path.join(__dirname, "../uploads/products");
if (!fs.existsSync(invoiceDir)) fs.mkdirSync(invoiceDir, { recursive: true });
if (!fs.existsSync(productDir)) fs.mkdirSync(productDir, { recursive: true });

// Storage rules
const storage = multer.diskStorage({
    destination: (req, file, cb) => {
        if (file.fieldname === "invoice") {
            cb(null, invoiceDir);
        } else {
            cb(null, productDir);
        }
    },
    filename: (req, file, cb) => {
        const uniqueSuffix = Date.now() + "-" + Math.round(Math.random() * 1e9);
        const ext = path.extname(file.originalname).toLowerCase();
        cb(null, `${file.fieldname}-${uniqueSuffix}${ext}`);
    }
});

// File type filter
const fileFilter = (req, file, cb) => {
    const allowedImages = ["image/jpeg", "image/jpg", "image/png"];
    const allowedInvoices = [...allowedImages, "application/pdf"];

    if (file.fieldname === "invoice") {
        if (allowedInvoices.includes(file.mimetype)) {
            cb(null, true);
        } else {
            cb(new Error("Invoice must be a PDF, JPG, or PNG file"), false);
        }
    } else if (file.fieldname === "productImage") {
        if (allowedImages.includes(file.mimetype)) {
            cb(null, true);
        } else {
            cb(new Error("Product image must be a JPG or PNG file"), false);
        }
    } else {
        cb(new Error("Unexpected file field"), false);
    }
};

const upload = multer({
    storage,
    fileFilter,
    limits: {
        fileSize: 5 * 1024 * 1024 // 5 MB max
    }
});

module.exports = upload;