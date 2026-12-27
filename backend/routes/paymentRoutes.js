const express = require("express");
const router = express.Router();

const protect = require("../middleware/authMiddleware");
const {
    upsertPayment,
    getAllPayments,
    getPaymentByProduct,
    markInstallmentPaid,
    deletePayment
} = require("../controllers/paymentController");

router.use(protect);

router.get("/", getAllPayments);
router.post("/:productId", upsertPayment);
router.get("/:productId", getPaymentByProduct);
router.put("/:productId/installments/:installmentNumber", markInstallmentPaid);
router.delete("/:productId", deletePayment);

module.exports = router;