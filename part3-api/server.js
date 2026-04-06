const express = require('express');
const router = express.Router();
const db = require('../db'); // Assuming Knex.js or similar query builder

router.get('/api/companies/:company_id/alerts/low-stock', async (req, res) => {
    try {
        const { company_id } = req.params;

        // Fetch low-stock data
        // 1. Join relationships
        // 2. Filter for products below threshold
        // 3. Filter for recent activity in the last 30 days using EXISTS
        const alertsRaw = await db('inventory as i')
            .join('products as p', 'i.product_id', 'p.id')
            .join('warehouses as w', 'i.warehouse_id', 'w.id')
            .leftJoin('product_suppliers as ps', 'p.id', 'ps.product_id')
            .leftJoin('suppliers as s', 'ps.supplier_id', 's.id')
            .where('p.company_id', company_id)
            .andWhereRaw('i.quantity <= i.low_stock_threshold')
            // Using EXISTS to check for recent sales activity (past 30 days) efficiently
            .whereExists(function() {
                this.select('*')
                    .from('inventory_transactions as it')
                    .whereRaw('it.inventory_id = i.id')
                    .andWhere('it.type', 'SALE')
                    .andWhere('it.created_at', '>=', db.raw("NOW() - INTERVAL '30 days'"));
            })
            .select(
                'p.id as product_id',
                'p.name as product_name',
                'p.sku',
                'w.id as warehouse_id',
                'w.name as warehouse_name',
                'i.quantity as current_stock',
                'i.low_stock_threshold as threshold',
                's.id as supplier_id',
                's.name as supplier_name',
                's.contact_email',
                'i.id as inventory_id' 
            );

        // Calculate 'days_until_stockout' using the 30-day velocity
        const alertsPromises = alertsRaw.map(async (alert) => {
            
            // Get total quantity sold in the last 30 days
            const recentSales = await db('inventory_transactions')
                .where('inventory_id', alert.inventory_id) 
                .andWhere('type', 'SALE')
                .andWhere('created_at', '>=', db.raw("NOW() - INTERVAL '30 days'"))
                .sum('change_amount as total_sold')
                .first();

            let daysUntilStockout = null;
            const totalSold = Math.abs(recentSales.total_sold || 0);
            
            // Calculate velocity: Average sales per day over 30 days
            const dailySalesVelocity = totalSold / 30; 
            
            if (dailySalesVelocity > 0) {
                daysUntilStockout = Math.ceil(alert.current_stock / dailySalesVelocity);
            }

            return {
                product_id: alert.product_id,
                product_name: alert.product_name,
                sku: alert.sku,
                warehouse_id: alert.warehouse_id,
                warehouse_name: alert.warehouse_name,
                current_stock: alert.current_stock,
                threshold: alert.threshold,
                days_until_stockout: daysUntilStockout,
                supplier: alert.supplier_id ? {
                    id: alert.supplier_id,
                    name: alert.supplier_name,
                    contact_email: alert.contact_email
                } : null
            };
        });

        const formattedAlerts = await Promise.all(alertsPromises);

        return res.status(200).json({
            alerts: formattedAlerts,
            total_alerts: formattedAlerts.length
        });

    } catch (error) {
        console.error("Low-Stock Alerts Error:", error);
        return res.status(500).json({ error: "Failed to retrieve alerts. Please try again." });
    }
});

module.exports = router;
