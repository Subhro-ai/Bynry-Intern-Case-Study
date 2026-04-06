-- Postgres / Standard SQL DDL 

CREATE TYPE product_type AS ENUM ('STANDARD', 'BUNDLE');
CREATE TYPE transaction_type AS ENUM ('SALE', 'RESTOCK', 'ADJUSTMENT');

CREATE TABLE companies (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE warehouses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES companies(id),
    name VARCHAR(255) NOT NULL,
    location VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE suppliers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    contact_email VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE products (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_id UUID REFERENCES companies(id),
    sku VARCHAR(100) UNIQUE NOT NULL,
    name VARCHAR(255) NOT NULL,
    type product_type DEFAULT 'STANDARD',
    price DECIMAL(10, 2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Index for fast lookup by SKU
CREATE INDEX idx_products_sku ON products(sku);

-- Connects products to their respective suppliers supporting varying pricing per supplier
CREATE TABLE product_suppliers (
    product_id UUID REFERENCES products(id),
    supplier_id UUID REFERENCES suppliers(id),
    supplier_price DECIMAL(10, 2) NOT NULL,
    PRIMARY KEY (product_id, supplier_id)
);

-- Handles bundling mechanisms
CREATE TABLE product_bundles (
    parent_bundle_id UUID REFERENCES products(id),
    child_product_id UUID REFERENCES products(id),
    quantity_required INTEGER NOT NULL CHECK (quantity_required > 0),
    PRIMARY KEY (parent_bundle_id, child_product_id)
);

-- Actual stock count mapped per warehouse + thresholds
CREATE TABLE inventory (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_id UUID REFERENCES products(id),
    warehouse_id UUID REFERENCES warehouses(id),
    quantity INTEGER NOT NULL DEFAULT 0,
    low_stock_threshold INTEGER NOT NULL DEFAULT 10,
    UNIQUE(product_id, warehouse_id)
);

-- Audit log to fulfill "Track when inventory levels change"
CREATE TABLE inventory_transactions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    inventory_id UUID REFERENCES inventory(id),
    change_amount INTEGER NOT NULL,
    type transaction_type NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_transactions_inventory_date ON inventory_transactions(inventory_id, created_at);
