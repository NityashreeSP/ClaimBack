const mongoose = require("mongoose");

const installmentSchema = new mongoose.Schema(
    {
        installmentNumber: {
            type: Number,
            required: true
        },
        dueDate: {
            type: Date,
            required: true
        },
        amount: {
            type: Number,
            required: true
        },
        status: {
            type: String,
            enum: ["pending", "paid", "overdue"],
            default: "pending"
        },
        paidDate: {
            type: Date,
            default: null
        }
    },
    { _id: false }
);

const paymentSchema = new mongoose.Schema(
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
            unique: true, // One payment/EMI record per product
            index: true
        },
        paymentMethod: {
            type: String,
            enum: [
                "full_payment",
                "credit_card_emi",
                "debit_card_emi",
                "bank_loan",
                "bnpl",
                "other_emi"
            ],
            required: true,
            default: "full_payment"
        },
        totalPrice: {
            type: Number,
            required: true,
            min: [0, "Total price cannot be negative"]
        },
        downPayment: {
            type: Number,
            default: 0,
            min: [0, "Down payment cannot be negative"]
        },
        emiAmount: {
            type: Number,
            default: 0,
            min: [0, "EMI amount cannot be negative"]
        },
        tenureMonths: {
            type: Number,
            default: 0,
            min: [0, "Tenure cannot be negative"]
        },
        interestRate: {
            type: Number,
            default: 0,
            min: [0, "Interest rate cannot be negative"]
        },
        providerName: {
            type: String,
            trim: true,
            default: "" // e.g., "HDFC Bank", "ICICI", "Bajaj Finserv"
        },
        emiStartDate: {
            type: Date,
            default: null
        },
        emiEndDate: {
            type: Date,
            default: null
        },
        dueDayOfMonth: {
            type: Number,
            min: 1,
            max: 31,
            default: null // e.g., 5 for the 5th of every month
        },
        schedule: [installmentSchema],
        isCompleted: {
            type: Boolean,
            default: false
        }
    },
    {
        timestamps: true
    }
);

const Payment = mongoose.model("Payment", paymentSchema);

module.exports = Payment;