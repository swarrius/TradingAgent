import json
import os
import boto3
import requests
from datetime import datetime
from decimal import Decimal

s3 = boto3.client('s3')
BUCKET_NAME = os.environ['BUCKET_NAME']

# Free API endpoints
ALPHA_VANTAGE_KEY = os.environ.get('ALPHA_VANTAGE_KEY', 'demo')
YAHOO_FINANCE_BASE = 'https://query1.finance.yahoo.com/v8/finance/chart/'

def handler(event, context):
    """Collect market data from USA, Europe, and Japan markets"""
    
    market_data = {
        'timestamp': int(datetime.now().timestamp()),
        'date': datetime.now().isoformat(),
        'markets': {}
    }
    
    # USA Market - S&P 500 ETF (SPY)
    market_data['markets']['USA'] = fetch_yahoo_data('SPY', 'USA')
    
    # Europe Market - Euro Stoxx 50 ETF (FEZ)
    market_data['markets']['EUROPE'] = fetch_yahoo_data('FEZ', 'EUROPE')
    
    # Japan Market - Nikkei 225 ETF (EWJ)
    market_data['markets']['JAPAN'] = fetch_yahoo_data('EWJ', 'JAPAN')
    
    # Cache to S3
    key = f"market-data/{datetime.now().strftime('%Y-%m-%d')}.json"
    s3.put_object(
        Bucket=BUCKET_NAME,
        Key=key,
        Body=json.dumps(market_data, default=str),
        ContentType='application/json'
    )
    
    return {
        'statusCode': 200,
        'body': json.dumps({
            'message': 'Market data collected successfully',
            's3_key': key,
            'data': market_data
        }, default=str)
    }

def fetch_yahoo_data(symbol, region):
    """Fetch data from Yahoo Finance API"""
    try:
        url = f"{YAHOO_FINANCE_BASE}{symbol}?interval=1d&range=5d"
        response = requests.get(url, timeout=10)
        data = response.json()
        
        result = data['chart']['result'][0]
        quote = result['indicators']['quote'][0]
        meta = result['meta']
        
        return {
            'symbol': symbol,
            'region': region,
            'price': float(meta['regularMarketPrice']),
            'previous_close': float(meta['previousClose']),
            'change_percent': ((meta['regularMarketPrice'] - meta['previousClose']) / meta['previousClose']) * 100,
            'volume': quote['volume'][-1] if quote['volume'] else 0,
            'currency': meta['currency']
        }
    except Exception as e:
        print(f"Error fetching {symbol}: {str(e)}")
        return {
            'symbol': symbol,
            'region': region,
            'error': str(e)
        }
