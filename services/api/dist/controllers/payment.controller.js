"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.renderMockCheckout = renderMockCheckout;
exports.processMockCallback = processMockCallback;
const client_1 = require("@prisma/client");
const socket_1 = require("../utils/socket");
const redis_1 = require("../utils/redis");
const prisma = new client_1.PrismaClient();
async function renderMockCheckout(req, res) {
    const { orderId, method } = req.query;
    if (!orderId || !method) {
        return res.status(400).send('Invalid Checkout Request');
    }
    try {
        const order = await prisma.order.findUnique({
            where: { id: orderId },
            include: {
                customer: true,
                restaurant: true
            }
        });
        if (!order) {
            return res.status(404).send('Order not found');
        }
        const brandColor = method === 'TELEBIRR' ? '#007DFE' : '#EC6023';
        const brandName = method === 'TELEBIRR' ? 'telebirr (Ethio Telecom)' : 'Chapa Financials';
        // A premium looking responsive gateway simulation screen
        const html = `
      <!DOCTYPE html>
      <html lang="en">
      <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Simbo Payment Gateway - ${brandName}</title>
        <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@300;400;600;800&display=swap" rel="stylesheet">
        <style>
          body {
            font-family: 'Outfit', sans-serif;
            background-color: #f7f9fc;
            margin: 0;
            display: flex;
            justify-content: center;
            align-items: center;
            height: 100vh;
            color: #2a2421;
          }
          .card {
            background: #ffffff;
            border-radius: 20px;
            box-shadow: 0 10px 30px rgba(0, 0, 0, 0.05);
            max-width: 450px;
            width: 90%;
            padding: 30px;
            text-align: center;
            box-sizing: border-box;
          }
          .header {
            margin-bottom: 25px;
          }
          .logo {
            font-size: 28px;
            font-weight: 800;
            color: ${brandColor};
            margin-bottom: 5px;
          }
          .sub {
            font-size: 14px;
            color: #7d879c;
            text-transform: uppercase;
            letter-spacing: 1px;
          }
          .amount {
            font-size: 40px;
            font-weight: 800;
            color: #2a2421;
            margin: 20px 0;
          }
          .currency {
            font-size: 20px;
            font-weight: 400;
            color: #7d879c;
          }
          .details {
            background-color: #f8fafc;
            border-radius: 12px;
            padding: 15px;
            margin-bottom: 30px;
            text-align: left;
            font-size: 14px;
          }
          .row {
            display: flex;
            justify-content: space-between;
            margin-bottom: 8px;
          }
          .row:last-child {
            margin-bottom: 0;
          }
          .label {
            color: #7d879c;
          }
          .value {
            font-weight: 600;
          }
          .btn {
            display: block;
            width: 100%;
            padding: 15px;
            border-radius: 12px;
            font-weight: 600;
            font-size: 16px;
            cursor: pointer;
            border: none;
            margin-bottom: 12px;
            transition: all 0.2s ease-in-out;
          }
          .btn-success {
            background-color: ${brandColor};
            color: white;
          }
          .btn-success:hover {
            opacity: 0.9;
            transform: translateY(-1px);
          }
          .btn-cancel {
            background-color: #f1f5f9;
            color: #475569;
          }
          .btn-cancel:hover {
            background-color: #e2e8f0;
          }
        </style>
      </head>
      <body>
        <div class="card">
          <div class="header">
            <div class="logo">${method}</div>
            <div class="sub">Simulated Payment Gateway</div>
          </div>
          <div class="amount">${order.total.toFixed(2)} <span class="currency">ETB</span></div>
          <div class="details">
            <div class="row">
              <span class="label">Merchant:</span>
              <span class="value">Simbo Delivery - ${order.restaurant.name}</span>
            </div>
            <div class="row">
              <span class="label">Customer:</span>
              <span class="value">${order.customer.name} (${order.customer.phone})</span>
            </div>
            <div class="row">
              <span class="label">Reference ID:</span>
              <span class="value">${order.id.substring(0, 8)}...</span>
            </div>
          </div>
          <form action="/api/payments/mock-callback" method="POST">
            <input type="hidden" name="orderId" value="${order.id}">
            <input type="hidden" name="status" value="SUCCESS">
            <button type="submit" class="btn btn-success">Authorize Payment</button>
          </form>
          <form action="/api/payments/mock-callback" method="POST">
            <input type="hidden" name="orderId" value="${order.id}">
            <input type="hidden" name="status" value="CANCELLED">
            <button type="submit" class="btn btn-cancel">Cancel Payment</button>
          </form>
        </div>
      </body>
      </html>
    `;
        return res.send(html);
    }
    catch (error) {
        return res.status(500).send('Error rendering checkout gateway');
    }
}
async function processMockCallback(req, res) {
    try {
        const { orderId, status } = req.body;
        if (!orderId || !status) {
            return res.status(400).json({ error: 'Missing params' });
        }
        const isSuccess = status === 'SUCCESS';
        const order = await prisma.order.update({
            where: { id: orderId },
            data: {
                paymentStatus: isSuccess ? 'PAID' : 'FAILED',
                status: isSuccess ? 'CONFIRMED' : 'CANCELLED'
            },
            include: {
                restaurant: {
                    select: {
                        name: true
                    }
                }
            }
        });
        const formattedOrder = {
            ...order,
            restaurantName: order.restaurant.name
        };
        // Broadcast status change
        const updatePayload = {
            orderId: order.id,
            status: order.status,
            data: formattedOrder
        };
        if ((0, redis_1.getRedisStatus)()) {
            await redis_1.redisPublisher.publish('order_updates', JSON.stringify(updatePayload));
        }
        else {
            (0, socket_1.emitOrderUpdate)(order.id, order.status, formattedOrder);
        }
        // Return a page that can auto-close if in WebView, or redirect
        const statusText = isSuccess ? 'Payment Successful!' : 'Payment Cancelled';
        const statusColor = isSuccess ? '#1E5E3A' : '#DC2626';
        const html = `
      <!DOCTYPE html>
      <html>
      <head>
        <title>Payment Result</title>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@400;600;800&display=swap" rel="stylesheet">
        <style>
          body {
            font-family: 'Outfit', sans-serif;
            display: flex;
            flex-direction: column;
            justify-content: center;
            align-items: center;
            height: 100vh;
            margin: 0;
            background-color: #f8fafc;
            color: #2a2421;
          }
          .container {
            text-align: center;
            background: white;
            padding: 40px;
            border-radius: 20px;
            box-shadow: 0 10px 30px rgba(0,0,0,0.05);
            max-width: 400px;
            width: 85%;
          }
          h1 {
            color: ${statusColor};
            margin-bottom: 10px;
          }
          p {
            color: #64748b;
            margin-bottom: 25px;
          }
          .btn {
            background-color: #2a2421;
            color: white;
            border: none;
            padding: 12px 24px;
            border-radius: 8px;
            font-weight: 600;
            text-decoration: none;
            cursor: pointer;
          }
        </style>
      </head>
      <body>
        <div class="container">
          <h1>${statusText}</h1>
          <p>Your Simbo Delivery order reference is <strong>${orderId.substring(0, 8)}...</strong></p>
          <button class="btn" onclick="window.close()">Go Back to App</button>
        </div>
        <script>
          // Send message to mobile app webview if listening
          try {
            window.parent.postMessage({ status: "${status}", orderId: "${orderId}" }, "*");
            if (window.FlutterInterface) {
              window.FlutterInterface.postMessage(JSON.stringify({ status: "${status}", orderId: "${orderId}" }));
            }
          } catch(e) {
            console.error(e);
          }
          
          // Auto-close after 3 seconds
          setTimeout(() => {
            window.close();
          }, 3000);
        </script>
      </body>
      </html>
    `;
        return res.send(html);
    }
    catch (error) {
        return res.status(500).json({ error: error.message || 'Server error' });
    }
}
