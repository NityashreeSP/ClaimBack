const express = require("express");
const router = express.Router();

const protect = require("../middleware/authMiddleware");
const upload = require("../middleware/uploadMiddleware");
const {
    uploadInvoice,
    uploadProductImage,
    getProductDocuments,
    downloadDocument,
    deleteDocument
} = require("../controllers/documentController");

router.use(protect);

router.post("/invoice/:productId", upload.single("invoice"), uploadInvoice);
router.post("/product-image/:productId", upload.single("productImage"), uploadProductImage);
router.get("/product/:productId", getProductDocuments);
router.get("/:id/download", downloadDocument);
router.delete("/:id", deleteDocument);

module.exports = router;