# src/pipeline.py  — run this: python src/pipeline.py
import logging
import time
import sys
import os

# Add project root to path
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))

from sqlalchemy import create_engine
from extract   import extract_orders, extract_customers, extract_products
from transform import run_transform
from load      import load_tables, validate_load, save_processed
from config    import DB_URL

logging.basicConfig(
    level  = logging.INFO,
    format = '%(asctime)s  [%(levelname)s]  %(message)s',
    datefmt= '%H:%M:%S'
)
log = logging.getLogger(__name__)

if __name__ == '__main__':
    t0 = time.time()
    log.info('=== Sales Pipeline START ===')

    # E — Extract
    log.info('Phase 1: Extract')
    orders    = extract_orders()
    customers = extract_customers()
    products  = extract_products()

    # T — Transform
    log.info('Phase 2: Transform')
    tables = run_transform(orders, customers, products)

    # Save processed CSVs
    save_processed(tables)

    # L — Load
    log.info('Phase 3: Load')
    load_tables(tables)
    validate_load(create_engine(DB_URL))

    elapsed = time.time() - t0
    log.info(f'=== Pipeline COMPLETE in {elapsed:.1f}s ===')
    # Document this time in your README as your '8x faster' proof point
