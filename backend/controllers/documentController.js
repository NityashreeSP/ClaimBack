const fs = require("fs");
const path = require("path");
const Document = require("../models/Document");
const Product = require("../models/Product");

// Helper: safely delete a file from disk if it exists
const removeFile = (filePath) => {
    if (filePath && fs.existsSync(filePath)) {
        fs.unlinkSync(filePath);
    }
};

// 1. Upload an invoice (PDF, JPG, PNG) for a product
const uploadInvoice = async (req, res) => {
    try {
        if (!req.file) {
            return res.status(400).json({
                success: false,
                message: "Please upload an invoice file (PDF, JPG, or PNG)"
            });
        }

        const product = await Product.findOne({
            _id: req.params.productId,
            user: req.user._id
        });

        if (!product) {
            removeFile(req.file.path); // Clean up orphaned file
            return res.status(404).json({
                success: false,
                message: "Product not found"
            });
        }

        const document = await Document.create({
            user: req.user._id,
            product: product._id,
            documentType: req.body.documentType || "invoice",
            originalName: req.file.originalname,
            fileName: req.file.filename,
            filePath: req.file.path,
            mimeType: req.file.mimetype,
            fileSize: req.file.size
        });

        return res.status(201).json({
            success: true,
            message: "Invoice uploaded successfully",
            document
        });
    } catch (error) {
        if (req.file) removeFile(req.file.path);
        console.error("Upload invoice error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to upload invoice"
        });
    }
};

// 2. Upload or replace a product image (JPG, PNG)
const uploadProductImage = async (req, res) => {
    try {
        if (!req.file) {
            return res.status(400).json({
                success: false,
                message: "Please upload a product image (JPG or PNG)"
            });
        }

        const product = await Product.findOne({
            _id: req.params.productId,
            user: req.user._id
        });

        if (!product) {
            removeFile(req.file.path);
            return res.status(404).json({
                success: false,
                message: "Product not found"
            });
        }

        // Delete old product image if replacing it
        if (product.productImage) {
            removeFile(product.productImage);
        }

        product.productImage = req.file.path;
        await product.save();

        return res.status(200).json({
            success: true,
            message: "Product image uploaded successfully",
            productImage: product.productImage
        });
    } catch (error) {
        if (req.file) removeFile(req.file.path);
        console.error("Upload product image error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to upload product image"
        });
    }
};

// 3. Get all documents for a specific product
const getProductDocuments = async (req, res) => {
    try {
        const documents = await Document.find({
            product: req.params.productId,
            user: req.user._id
        }).sort({ createdAt: -1 });

        return res.status(200).json({
            success: true,
            count: documents.length,
            documents
        });
    } catch (error) {
        console.error("Get documents error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to fetch documents"
        });
    }
};

// 4. Download / view a document (owner only)
const downloadDocument = async (req, res) => {
    try {
        const document = await Document.findOne({
            _id: req.params.id,
            user: req.user._id
        });

        if (!document) {
            return res.status(404).json({
                success: false,
                message: "Document not found"
            });
        }

        if (!fs.existsSync(document.filePath)) {
            return res.status(404).json({
                success: false,
                message: "File no longer exists on server"
            });
        }

        return res.download(path.resolve(document.filePath), document.originalName);
    } catch (error) {
        console.error("Download document error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to download document"
        });
    }
};

// 5. Delete a document (DB + disk)
const deleteDocument = async (req, res) => {
    try {
        const document = await Document.findOneAndDelete({
            _id: req.params.id,
            user: req.user._id
        });

        if (!document) {
            return res.status(404).json({
                success: false,
                message: "Document not found"
            });
        }

        removeFile(document.filePath);

        return res.status(200).json({
            success: true,
            message: "Document deleted successfully"
        });
    } catch (error) {
        console.error("Delete document error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to delete document"
        });
    }
};

module.exports = {
    uploadInvoice,
    uploadProductImage,
    getProductDocuments,
    downloadDocument,
    deleteDocument
};