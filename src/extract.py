# src/extract.py
import pandas as pd
import numpy as np
import logging
import sys
import os

# Add project root to path so config can be imported
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))
from config import RAW_DIR

log = logging.getLogger(__name__)


def profile(df: pd.DataFrame, name: str) -> None:
    """Print data quality snapshot — screenshot this for your README."""
    log.info(f'\n=== {name} profile ===')
    log.info(f'  Shape       : {df.shape}')
    null_counts = df.isnull().sum()
    nulls_found = null_counts[null_counts > 0]
    if len(nulls_found) > 0:
        log.info(f'  Nulls       :\n{nulls_found}')
    else:
        log.info(f'  Nulls       : None')
    log.info(f'  Duplicates  : {df.duplicated().sum()}')
    log.info(f'  Dtypes      :\n{df.dtypes}')


def extract_orders() -> pd.DataFrame:
    df = pd.read_csv(f'{RAW_DIR}orders.csv', encoding='latin-1')
    profile(df, 'orders')
    return df


def extract_customers() -> pd.DataFrame:
    df = pd.read_csv(f'{RAW_DIR}customers.csv', encoding='latin-1')
    profile(df, 'customers')
    return df


def extract_products() -> pd.DataFrame:
    df = pd.read_csv(f'{RAW_DIR}products.csv', encoding='latin-1')
    profile(df, 'products')
    return df
