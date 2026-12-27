const Payment = require("../models/Payment");
const Product = require("../models/Product");

// Helper: compute live summary (outstanding balance, overdue status, counts)
const buildPaymentSummary = (payment) => {
    const today = new Date();
    today.setHours(0, 0, 0, 0);

    let paidCount = 0;
    let pendingCount = 0;
    let overdueCount = 0;
    let outstandingBalance = 0;

    if (payment.paymentMethod === "full_payment") {
        return {
            paidCount: 1,
            pendingCount: 0,
            overdueCount: 0,
            outstandingBalance: 0,
            isCompleted: true
        };
    }

    const updatedSchedule = payment.schedule.map((item) => {
        const due = new Date(item.dueDate);
        due.setHours(0, 0, 0, 0);

        let currentStatus = item.status;
        if (currentStatus === "paid") {
            paidCount++;
        } else {
            outstandingBalance += item.amount;
            if (due < today) {
                currentStatus = "overdue";
                overdueCount++;
            } else {
                currentStatus = "pending";
                pendingCount++;
            }
        }

        return {
            installmentNumber: item.installmentNumber,
            dueDate: item.dueDate,
            amount: item.amount,
            status: currentStatus,
            paidDate: item.paidDate
        };
    });

    return {
        paidCount,
        pendingCount,
        overdueCount,
        outstandingBalance,
        isCompleted: pendingCount === 0 && overdueCount === 0 && payment.schedule.length > 0,
        schedule: updatedSchedule
    };
};

// 1. Add or update payment / EMI plan for a product
const upsertPayment = async (req, res) => {
    try {
        const product = await Product.findOne({
            _id: req.params.productId,
            user: req.user._id
        });

        if (!product) {
            return res.status(404).json({
                success: false,
                message: "Product not found"
            });
        }

        const {
            paymentMethod = "full_payment",
            totalPrice = product.price,
            downPayment = 0,
            emiAmount = 0,
            tenureMonths = 0,
            interestRate = 0,
            providerName = "",
            emiStartDate = null,
            dueDayOfMonth = null
        } = req.body;

        let schedule = [];
        let emiEndDate = null;
        let isCompleted = false;

        if (paymentMethod === "full_payment") {
            isCompleted = true;
        } else {
            if (!tenureMonths || tenureMonths <= 0 || !emiAmount || emiAmount <= 0 || !emiStartDate) {
                return res.status(400).json({
                    success: false,
                    message: "For EMI plans, emiAmount, tenureMonths, and emiStartDate are required"
                });
            }

            const start = new Date(emiStartDate);

            // Auto-generate monthly instalments
            for (let i = 0; i < Number(tenureMonths); i++) {
                const dueDate = new Date(start);
                dueDate.setMonth(start.getMonth() + i);

                if (dueDayOfMonth) {
                    dueDate.setDate(Number(dueDayOfMonth));
                }

                schedule.push({
                    installmentNumber: i + 1,
                    dueDate,
                    amount: Number(emiAmount),
                    status: "pending",
                    paidDate: null
                });
            }

            emiEndDate = schedule[schedule.length - 1].dueDate;
        }

        const payment = await Payment.findOneAndUpdate(
            { product: product._id, user: req.user._id },
            {
                user: req.user._id,
                product: product._id,
                paymentMethod,
                totalPrice: Number(totalPrice),
                downPayment: Number(downPayment),
                emiAmount: paymentMethod === "full_payment" ? 0 : Number(emiAmount),
                tenureMonths: paymentMethod === "full_payment" ? 0 : Number(tenureMonths),
                interestRate: Number(interestRate),
                providerName,
                emiStartDate: paymentMethod === "full_payment" ? null : emiStartDate,
                emiEndDate,
                dueDayOfMonth: paymentMethod === "full_payment" ? null : dueDayOfMonth,
                schedule,
                isCompleted
            },
            {
                new: true,
                upsert: true,
                runValidators: true
            }
        );

        const summary = buildPaymentSummary(payment);

        return res.status(200).json({
            success: true,
            message: "Payment plan saved successfully",
            payment,
            summary
        });
    } catch (error) {
        if (error.name === "ValidationError" || error.name === "CastError") {
            return res.status(400).json({
                success: false,
                message: error.message
            });
        }

        console.error("Save payment error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to save payment plan"
        });
    }
};

// 2. Get all payment/EMI records for the logged-in user
const getAllPayments = async (req, res) => {
    try {
        const payments = await Payment.find({ user: req.user._id })
            .populate("product", "productName brand sellerName price")
            .sort({ createdAt: -1 });

        const data = payments.map((p) => ({
            payment: p,
            summary: buildPaymentSummary(p)
        }));

        return res.status(200).json({
            success: true,
            count: data.length,
            payments: data
        });
    } catch (error) {
        console.error("Get all payments error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to fetch payments"
        });
    }
};

// 3. Get payment/EMI details for a single product
const getPaymentByProduct = async (req, res) => {
    try {
        const payment = await Payment.findOne({
            product: req.params.productId,
            user: req.user._id
        }).populate("product", "productName brand sellerName price");

        if (!payment) {
            return res.status(404).json({
                success: false,
                message: "No payment record found for this product"
            });
        }

        const summary = buildPaymentSummary(payment);

        return res.status(200).json({
            success: true,
            payment,
            summary
        });
    } catch (error) {
        console.error("Get payment error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to fetch payment record"
        });
    }
};

// 4. Mark a specific EMI instalment as paid
const markInstallmentPaid = async (req, res) => {
    try {
        const payment = await Payment.findOne({
            product: req.params.productId,
            user: req.user._id
        });

        if (!payment) {
            return res.status(404).json({
                success: false,
                message: "Payment record not found"
            });
        }

        const num = Number(req.params.installmentNumber);
        const installment = payment.schedule.find((item) => item.installmentNumber === num);

        if (!installment) {
            return res.status(404).json({
                success: false,
                message: `Installment #${num} not found`
            });
        }

        installment.status = "paid";
        installment.paidDate = req.body.paidDate ? new Date(req.body.paidDate) : new Date();

        // Check if every instalment is now paid
        payment.isCompleted = payment.schedule.every((item) => item.status === "paid");

        await payment.save();

        const summary = buildPaymentSummary(payment);

        return res.status(200).json({
            success: true,
            message: payment.isCompleted
                ? `Installment #${num} paid! All EMIs completed.`
                : `Installment #${num} marked as paid.`,
            payment,
            summary
        });
    } catch (error) {
        console.error("Mark installment paid error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to update installment"
        });
    }
};

// 5. Delete payment record
const deletePayment = async (req, res) => {
    try {
        const payment = await Payment.findOneAndDelete({
            product: req.params.productId,
            user: req.user._id
        });

        if (!payment) {
            return res.status(404).json({
                success: false,
                message: "Payment record not found"
            });
        }

        return res.status(200).json({
            success: true,
            message: "Payment record deleted successfully"
        });
    } catch (error) {
        console.error("Delete payment error:", error.message);
        return res.status(500).json({
            success: false,
            message: "Failed to delete payment record"
        });
    }
};

module.exports = {
    upsertPayment,
    getAllPayments,
    getPaymentByProduct,
    markInstallmentPaid,
    deletePayment,
    buildPaymentSummary
};