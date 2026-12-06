import { Response } from 'express';
import pool from '../config/db';
import { AuthRequest } from '../middleware/auth.middleware';
import { getDashboardExtras } from './farmer.features.controller';

const num = (value: unknown) => Number(value ?? 0);

export const getProductsSummary = async (farmerId: number) => {
  try {
    const result = await pool.query(`
      SELECT
        COUNT(*)::int AS total_products,
        COUNT(*) FILTER (WHERE status = 'ready')::int AS available_products,
        COUNT(*) FILTER (WHERE stok <= 10)::int AS low_stock_products,
        COALESCE((SELECT AVG(rating) FROM products WHERE farmer_id = $1), 0)::numeric(5,2) AS avg_rating
      FROM products WHERE farmer_id = $1
    `, [farmerId]);

    const row = result.rows[0];
    return {
      total_products: Number(row?.total_products ?? 0),
      available_products: Number(row?.available_products ?? 0),
      low_stock_products: Number(row?.low_stock_products ?? 0),
      avg_rating: Number(row?.avg_rating ?? 0),
    };
  } catch {
    return {
      total_products: 0,
      available_products: 0,
      low_stock_products: 0,
      avg_rating: 0,
    };
  }
};

export const getDashboard = async (req: AuthRequest, res: Response) => {
  const farmerId = req.user!.id;

  try {
    const [productsResult, ordersResult, monthly, extras] = await Promise.all([
      getProductsSummary(farmerId),
      pool.query(
        `SELECT
           COUNT(*) AS total_orders,
           COUNT(*) FILTER (WHERE status = 'completed') AS completed_orders,
           COUNT(*) FILTER (WHERE status = 'pending') AS pending_orders,
           COUNT(*) FILTER (WHERE status = 'confirmed') AS confirmed_orders,
           COUNT(*) FILTER (WHERE status = 'processing') AS processing_orders,
           COUNT(*) FILTER (WHERE status = 'shipped') AS shipped_orders,
           COUNT(*) FILTER (WHERE status = 'cancelled') AS cancelled_orders,
           COUNT(DISTINCT buyer_id) AS total_buyers,
           COALESCE(SUM(total_harga) FILTER (WHERE status = 'completed'), 0) AS total_revenue
         FROM orders
         WHERE farmer_id = $1`,
        [farmerId]
      ),
      pool.query(
        `SELECT
           COALESCE(SUM(total_harga) FILTER (
             WHERE status = 'completed'
               AND date_trunc('month', created_at) = date_trunc('month', NOW())
           ), 0) AS this_month,
           COALESCE(SUM(total_harga) FILTER (
             WHERE status = 'completed'
               AND date_trunc('month', created_at) = date_trunc('month', NOW()) - interval '1 month'
           ), 0) AS last_month,
           COUNT(*) FILTER (
             WHERE date_trunc('month', created_at) = date_trunc('month', NOW())
           ) AS orders_this_month,
           COUNT(*) FILTER (
             WHERE date_trunc('month', created_at) = date_trunc('month', NOW()) - interval '1 month'
           ) AS orders_last_month
         FROM orders
         WHERE farmer_id = $1`,
        [farmerId]
      ),
      getDashboardExtras(farmerId),
    ]);

    const products = productsResult;
    const orders = ordersResult.rows[0] ?? {};
    const month = monthly.rows[0] ?? {};
    const totalRevenue = num(orders.total_revenue);
    const thisMonth = num(month.this_month);
    const lastMonth = num(month.last_month);
    const revenueGrowth = lastMonth > 0
      ? ((thisMonth - lastMonth) / lastMonth) * 100
      : thisMonth > 0 ? 100 : 0;
    const ordersThis = num(month.orders_this_month);
    const ordersLast = num(month.orders_last_month);
    const orderGrowth = ordersLast > 0
      ? ((ordersThis - ordersLast) / ordersLast) * 100
      : ordersThis > 0 ? 100 : 0;

    res.status(200).json({
      role: req.user!.role,
      dashboard: {
        total_products: products.total_products,
        available_products: products.available_products,
        total_orders: num(orders.total_orders),
        completed_orders: num(orders.completed_orders),
        total_revenue: totalRevenue,
        stats: {
          total_products: products.total_products,
          available_products: products.available_products,
          low_stock_products: products.low_stock_products,
          avg_rating: products.avg_rating,
          total_orders: num(orders.total_orders),
          completed_orders: num(orders.completed_orders),
          pending_orders: num(orders.pending_orders),
          total_buyers: num(orders.total_buyers),
          total_revenue: totalRevenue,
          this_month_revenue: thisMonth,
          last_month_revenue: lastMonth,
          revenue_growth: revenueGrowth,
          order_growth: orderGrowth,
        },
        status_counts: {
          pending: num(orders.pending_orders),
          confirmed: num(orders.confirmed_orders),
          processing: num(orders.processing_orders),
          shipped: num(orders.shipped_orders),
          completed: num(orders.completed_orders),
          cancelled: num(orders.cancelled_orders),
        },
        ...extras,
      },
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const getSalesChart = async (req: AuthRequest, res: Response) => {
  try {
    const { getDashboardExtras } = await import('./farmer.features.controller');
    const extras = await getDashboardExtras(req.user!.id);
    res.status(200).json({ sales_chart: extras.sales_chart });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};
