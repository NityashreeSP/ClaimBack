const nodemailer = require("nodemailer");

const sendEmail = async ({ to, subject, text }) => {
    if (!process.env.EMAIL_USER || !process.env.EMAIL_PASS) {
        return; // Email credentials not configured yet
    }

    const transporter = nodemailer.createTransport({
        service: "gmail",
        auth: {
            user: process.env.EMAIL_USER,
            pass: process.env.EMAIL_PASS // Use a Gmail App Password
        }
    });

    await transporter.sendMail({
        from: `"ClaimBack" <${process.env.EMAIL_USER}>`,
        to,
        subject,
        text
    });
};

module.exports = sendEmail;