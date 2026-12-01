import express from 'express';
import swaggerUi from 'swagger-ui-express';
import { swaggerSpec } from './config/swagger';
import { errorHandler } from './middleware/error.middleware';
import { docsGuard, isDocsEnabled } from './middleware/docs.middleware';
import authRoutes from './routes/auth.route';
import userRoutes from './routes/user.route';
import productRoutes from './routes/product.route';
import categoryRoutes from './routes/category.route';
import cartRoutes from './routes/cart.route';
import orderRoutes from './routes/order.route';
import chatRoutes from './routes/chat.route';
import negotiationRoutes from './routes/negotiation.route';
import paymentRoutes from './routes/payment.route';
import dashboardRoutes from './routes/dashboard.route';
import farmerRoutes from './routes/farmer.route';
import harvestRoutes from './routes/harvest.route';
import reviewRoutes from './routes/review.route';
import notificationRoutes from './routes/notification.route';
import uploadRoutes from './routes/upload.route';
import shippingRoutes from './routes/shipping.route';

const PORT = process.env.PORT || 5000;
const isVercel = process.env.VERCEL === '1';
const app = express();

app.use(express.json({ limit: '25mb' }));
app.use(express.urlencoded({ extended: true, limit: '25mb' }));

// CORS: allow all origins (mobile web + API clients). Upgrade: restrict to known frontends via process.env.
app.use((_req, res, next) => {
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET,POST,PUT,PATCH,DELETE,OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization, Accept');
  res.setHeader('Access-Control-Max-Age', '86400');
  if (_req.method === 'OPTIONS') {
    res.status(204).end();
    return;
  }
  next();
});

app.get('/', (_req, res) => {
  res.json({ message: 'bERHASIL' });
}); 


app.use('/api/auth', authRoutes);
app.use('/api/users', userRoutes);
app.use('/api/products', productRoutes);
app.use('/api/categories', categoryRoutes);
app.use('/api/cart', cartRoutes);
app.use('/api/orders', orderRoutes);
app.use('/api/chats', chatRoutes);
app.use('/api/negotiations', negotiationRoutes);
app.use('/api/payments', paymentRoutes);
app.use('/api/dashboard', dashboardRoutes);
app.use('/api/farmers', farmerRoutes);
app.use('/api/harvests', harvestRoutes);
app.use('/api/reviews', reviewRoutes);
app.use('/api/notifications', notificationRoutes);
app.use('/api/upload', uploadRoutes);
app.use('/api/shipping', shippingRoutes);

if (isDocsEnabled()) {
  const CSS_URL = 'https://cdnjs.cloudflare.com/ajax/libs/swagger-ui/4.1.0/swagger-ui.min.css';
  const JS_URLS = [
    'https://cdnjs.cloudflare.com/ajax/libs/swagger-ui/4.1.0/swagger-ui-bundle.js',
    'https://cdnjs.cloudflare.com/ajax/libs/swagger-ui/4.1.0/swagger-ui-standalone-preset.js',
  ];
  app.get('/api-docs.json', docsGuard, (_req, res) => {
    res.json(swaggerSpec);
  });
  app.use(
    '/api-docs',
    docsGuard,
    swaggerUi.serve,
    swaggerUi.setup(swaggerSpec, {
      customSiteTitle: 'KompasDesa API Docs',
      customCssUrl: CSS_URL,
      customJs: JS_URLS,
      swaggerOptions: {
        persistAuthorization: !isVercel && process.env.NODE_ENV !== 'production',
        displayRequestDuration: true,
      },
    })
  );
}

app.use(errorHandler);

app.use((_req, res) => {
  res.status(404).json({ error: 'Endpoint tidak ditemukan' });
});

export default app;

if (!isVercel) {
  app.listen(PORT, () => {
    console.log(`KompasDesa API listening on port ${PORT}`);
  });
}