# src/load.py
import logging
import pandas as pd
from sqlalchemy import create_engine, text
import sys
import os

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))
from config import DB_URL, PROCESSED_DIR

log = logging.getLogger(__name__)

# Load order matters — dimensions before fact (foreign key constraints)
LOAD_ORDER = ['dim_date', 'dim_geography', 'dim_customers',
              'dim_products', 'fact_sales']


def save_processed(tables: dict) -> None:
    """Save cleaned tables to data/processed/ as CSVs for inspection."""
    os.makedirs(PROCESSED_DIR, exist_ok=True)
    for name, df in tables.items():
        path = f'{PROCESSED_DIR}{name}.csv'
        df.to_csv(path, index=False)
        log.info(f'Saved processed CSV → {path}')


def load_tables(tables: dict) -> None:
    engine = create_engine(DB_URL, echo=False)
    with engine.connect() as conn:
        conn.execute(text('SET FOREIGN_KEY_CHECKS = 0;'))
        
        # Truncate tables first to make pipeline repeatable
        for table_name in reversed(LOAD_ORDER):
            conn.execute(text(f'TRUNCATE TABLE {table_name};'))
        conn.commit()
        
    for table_name in LOAD_ORDER:
        df = tables[table_name]
        df.to_sql(
            name      = table_name,
            con       = engine,
            if_exists = 'append',
            index     = False,
            chunksize = 500,
            method    = 'multi'
        )
        log.info(f'Loaded {len(df):,} rows → {table_name}')
        
    # Re-enable FK checks after load
    with engine.connect() as conn:
        conn.execute(text('SET FOREIGN_KEY_CHECKS = 1;'))
        conn.commit()
    log.info('All tables loaded. FK checks re-enabled.')


def validate_load(engine) -> None:
    """Quick row-count sanity check after load."""
    checks = ['dim_date', 'dim_geography', 'dim_customers',
              'dim_products', 'fact_sales']
    with engine.connect() as conn:
        for t in checks:
            n = conn.execute(text(f'SELECT COUNT(*) FROM {t}')).scalar()
            log.info(f'  {t:<20} : {n:,} rows')
