# Bynry Intern Case Study Solution

**Candidate:** Subhrajyoti Singha
**Role:** Backend Engineering Intern
**Project:** StockFlow B2B Inventory Management

Welcome to my case study submission repository! I've structured my solution into three core parts as requested.

## Part 1: Code Review & Debugging

I noticed a few critical bugs in the original Flask endpoint. 

### Issues I found:

1. **Broken Transactions (Atomicity):**
   - **Issue:** The code commits the database session twice—once after creating the product, and again after making the inventory.
   - **Impact:** If creating the inventory fails (like passing a bad warehouse ID), the product still gets saved. This leaves "ghost" products without inventory tracking, which causes bugs down the line.

2. **Missing Input Validation:**
   - **Issue:** It blindly reads `data['name']` and `data['initial_quantity']` without checking if they actually exist.
   - **Impact:** If the frontend misses a field, the app throws a KeyError and crashes with a 500 error instead of returning a helpful 400 Bad Request.

3. **Putting `warehouse_id` on the Product model:**
   - **Issue:** The prompt says products can exist in multiple warehouses, but the code hardcodes `warehouse_id` directly onto the Product.
   - **Impact:** This design physically restricts a product to just one warehouse. The `warehouse_id` belongs on the Inventory tracking table.

4. **Ignoring duplicate SKUs:**
   - **Issue:** There's no exception handling block catching `IntegrityError` for duplicate SKUs.
   - **Impact:** If a user submits an existing SKU, the server crashes.

### Corrected Code:
Please check `part1-debugging/app.py` for my rewritten route with transactional safety and basic validation.

---

## Part 2: Database Design

### Questions for the Product Team:
Before I'd actually build this, I would need a few clarifications covering missing requirements:
1. **Bundles:** Do we pre-package bundles and treat them as their own inventory, or do we assemble them on the fly and deduct stock from the original items?
2. **Suppliers:** Can multiple suppliers provide the same product? Do they have different prices?
3. **The Ledger:** Does the 'inventory changes' requirement mean we need a full audit log of who changed what and when, or just the current count?

### My Schema Setup:
I chose a relational database design (like Postgres) because we need strict ACID compliance for inventory and money.
Check `part2-database/schema.sql` for the full Data Definition Language (DDL) representation of the tables.

---

## Part 3: API Implementation

A few assumptions I made to write this:
- The `low_stock_threshold` lives on the `inventory` table, since different warehouses might need different thresholds.
- To check "recent sales activity", I explicitly query for items that have a 'SALE' record in the `inventory_transactions` table from the last 30 days.

I wrote the endpoint using Node.js, Express, and Knex.js to safely query the database without fetching too much into memory. 
Check `part3-api/server.js` for the completed endpoint.
