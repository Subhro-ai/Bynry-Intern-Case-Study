from flask import Flask, request, jsonify
from sqlalchemy.exc import IntegrityError
import logging

app = Flask(__name__)

# Assuming standard db imports and setup for SQLAlchemy
# from models import db, Product, Inventory, InventoryTransaction

@app.route('/api/products', methods=['POST'])
def create_product():
    data = request.json
    
    # 1. Validation for missing or required fields
    required_fields = ['name', 'sku', 'price', 'warehouse_id', 'initial_quantity']
    if not all(field in data for field in required_fields):
        return jsonify({"error": "Missing one or more required fields"}), 400
    
    try:
        # 2. Create new product (Removed warehouse_id from here)
        product = Product(
            name=data['name'],
            sku=data['sku'],
            price=float(data['price'])  # Cast to float to handle decimals
        )
        
        db.session.add(product)
        # Flush pushes the object to DB to generate product.id without committing the transaction
        db.session.flush() 
        
        # 3. Update inventory count
        inventory = Inventory(
            product_id=product.id,
            warehouse_id=data['warehouse_id'],
            quantity=int(data['initial_quantity']) # Ensuring int enforcement
        )
        
        db.session.add(inventory)
        
        # 4. Tracking inventory level changes (audit log piece)
        # Depending on schema, we log the first restock.
        inventory_audit = InventoryTransaction(
             inventory_id=inventory.id,
             change_amount=int(data['initial_quantity']),
             transaction_type="RESTOCK"
        )
        db.session.add(inventory_audit)

        # 5. Single Commit: Ensuring database atomicity across Product, Inventory, and Ledger
        db.session.commit()
        
        return jsonify({
            "message": "Product created successfully", 
            "product_id": product.id
        }), 201

    except IntegrityError:
        # Rollback prevents corrupted half-transactions
        db.session.rollback()
        return jsonify({"error": "A product with this SKU already exists"}), 409
    except ValueError:
        db.session.rollback()
        return jsonify({"error": "Invalid data format provided for price or quantity"}), 400
    except Exception as e:
        db.session.rollback()
        logging.error(f"Error creating product: {e}")
        return jsonify({"error": "Internal server error"}), 500
