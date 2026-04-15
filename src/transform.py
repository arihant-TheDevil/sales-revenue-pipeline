# src/transform.py
import pandas as pd
import numpy as np
import logging

log = logging.getLogger(__name__)


# ── Date dimension builder ──────────────────────────────────────────────
def build_dim_date(orders: pd.DataFrame) -> pd.DataFrame:
    orders = orders.copy()
    orders['Order Date'] = pd.to_datetime(orders['Order Date'])
    orders['Ship Date']  = pd.to_datetime(orders['Ship Date'])
    all_dates = pd.concat([orders['Order Date'], orders['Ship Date']]).dropna()
    date_range = pd.date_range(all_dates.min(), all_dates.max(), freq='D')
    dim_date = pd.DataFrame({'full_date': date_range})
    dim_date['date_key']      = dim_date['full_date'].dt.strftime('%Y%m%d').astype(int)
    dim_date['day_of_week']   = dim_date['full_date'].dt.dayofweek + 1
    dim_date['day_name']      = dim_date['full_date'].dt.day_name()
    dim_date['day_of_month']  = dim_date['full_date'].dt.day
    dim_date['week_of_year']  = dim_date['full_date'].dt.isocalendar().week.astype(int)
    dim_date['month_num']     = dim_date['full_date'].dt.month
    dim_date['month_name']    = dim_date['full_date'].dt.month_name()
    dim_date['quarter']       = dim_date['full_date'].dt.quarter
    dim_date['year']          = dim_date['full_date'].dt.year
    dim_date['is_weekend']    = (dim_date['day_of_week'] >= 6).astype(int)
    dim_date['fiscal_quarter'] = ('FY' +
                                   dim_date['year'].astype(str).str[-2:] + '-Q' +
                                   dim_date['quarter'].astype(str))
    log.info(f'dim_date built: {len(dim_date)} rows')
    return dim_date


# ── Geography dimension ────────────────────────────────────────────────
def build_dim_geography(customers: pd.DataFrame) -> pd.DataFrame:
    geo_cols = ['Country', 'Region', 'State', 'City', 'Postal Code']
    dim_geo  = customers[geo_cols].drop_duplicates().reset_index(drop=True)
    dim_geo.columns = ['country', 'region', 'state', 'city', 'postal_code']
    dim_geo['geo_key'] = dim_geo.index + 1
    log.info(f'dim_geography built: {len(dim_geo)} rows')
    return dim_geo


# ── Customer dimension ─────────────────────────────────────────────────
def build_dim_customers(customers: pd.DataFrame,
                        dim_geo: pd.DataFrame) -> pd.DataFrame:
    customers = customers.drop_duplicates('Customer ID').copy()
    dim_cust = customers.merge(
        dim_geo,
        left_on=['Country', 'Region', 'State', 'City', 'Postal Code'],
        right_on=['country', 'region', 'state', 'city', 'postal_code'],
        how='left'
    )[['Customer ID', 'Customer Name', 'Segment', 'geo_key']]
    dim_cust.columns = ['customer_id', 'customer_name', 'segment', 'geo_key']
    dim_cust = dim_cust.reset_index(drop=True)
    dim_cust['customer_key'] = dim_cust.index + 1
    log.info(f'dim_customers built: {len(dim_cust)} rows')
    return dim_cust


# ── Product dimension ───────────────────────────────────────────────────
def build_dim_products(products: pd.DataFrame) -> pd.DataFrame:
    dim_prod = products.drop_duplicates('Product ID').reset_index(drop=True)
    dim_prod.columns = ['product_id', 'category', 'sub_category', 'product_name']
    dim_prod['product_key'] = dim_prod.index + 1
    log.info(f'dim_products built: {len(dim_prod)} rows')
    return dim_prod


# ── Fact table ─────────────────────────────────────────────────────────
def build_fact_sales(orders: pd.DataFrame,
                     dim_cust: pd.DataFrame,
                     dim_prod: pd.DataFrame) -> pd.DataFrame:
    orders = orders.copy()
    orders['Order Date'] = pd.to_datetime(orders['Order Date'])
    orders['Ship Date']  = pd.to_datetime(orders['Ship Date'])

    # Surrogate key lookups
    orders = orders.merge(dim_cust[['customer_id', 'customer_key']],
                          left_on='Customer ID', right_on='customer_id', how='left')
    orders = orders.merge(dim_prod[['product_id', 'product_key']],
                          left_on='Product ID', right_on='product_id', how='left')

    # Date keys (YYYYMMDD integer)
    orders['order_date_key'] = orders['Order Date'].dt.strftime('%Y%m%d').astype(int)
    orders['ship_date_key']  = orders['Ship Date'].dt.strftime('%Y%m%d').astype(int)

    # Derived metrics
    orders['unit_price']    = orders['Sales']  / orders['Quantity'].replace(0, np.nan)
    orders['profit_margin'] = orders['Profit'] / orders['Sales'].replace(0, np.nan)
    orders['days_to_ship']  = (orders['Ship Date'] - orders['Order Date']).dt.days
    orders['is_loss']       = (orders['Profit'] < 0).astype(int)

    fact = orders[['Order ID', 'order_date_key', 'ship_date_key',
                   'customer_key', 'product_key', 'Ship Mode',
                   'Quantity', 'unit_price', 'Discount',
                   'Sales', 'Profit', 'profit_margin',
                   'days_to_ship', 'is_loss']].copy()
    fact.columns = ['order_id', 'order_date_key', 'ship_date_key',
                    'customer_key', 'product_key', 'ship_mode',
                    'quantity', 'unit_price', 'discount',
                    'sales', 'profit', 'profit_margin',
                    'days_to_ship', 'is_loss']

    # Clip extreme margin values (data quality)
    fact['profit_margin'] = fact['profit_margin'].clip(-5, 5)
    log.info(f'fact_sales built: {len(fact)} rows')
    return fact


def run_transform(orders, customers, products):
    dim_date = build_dim_date(orders)
    dim_geo  = build_dim_geography(customers)
    dim_cust = build_dim_customers(customers, dim_geo)
    dim_prod = build_dim_products(products)
    fact     = build_fact_sales(orders, dim_cust, dim_prod)
    return {
        'dim_date'      : dim_date,
        'dim_geography' : dim_geo,
        'dim_customers' : dim_cust,
        'dim_products'  : dim_prod,
        'fact_sales'    : fact
    }
