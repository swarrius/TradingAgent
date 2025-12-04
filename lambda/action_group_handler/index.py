import json
import os
import boto3
from datetime import datetime
from decimal import Decimal
import uuid

s3 = boto3.client('s3')
dynamodb = boto3.resource('dynamodb')

BUCKET_NAME = os.environ['BUCKET_NAME']
PORTFOLIO_TABLE = dynamodb.Table(os.environ['PORTFOLIO_TABLE'])
TRADES_TABLE = dynamodb.Table(os.environ['TRADES_TABLE'])

INITIAL_CASH = 1000  # €1,000 starting capital

def handler(event, context):
    """Handle Bedrock Agent action group requests"""
    
    print(f"Received event: {json.dumps(event)}")
    
    action = event.get('actionGroup')
    api_path = event.get('apiPath')
    parameters = event.get('parameters', [])
    request_body = event.get('requestBody', {})
    
    # Route to appropriate handler
    if api_path == '/analyze-markets':
        result = analyze_markets()
    elif api_path == '/get-portfolio':
        result = get_portfolio()
    elif api_path == '/execute-trade':
        result = execute_trade(request_body)
    elif api_path == '/calculate-metrics':
        result = calculate_metrics()
    else:
        result = {'error': f'Unknown API path: {api_path}'}
    
    return {
        'messageVersion': '1.0',
        'response': {
            'actionGroup': action,
            'apiPath': api_path,
            'httpMethod': event.get('httpMethod'),
            'httpStatusCode': 200,
            'responseBody': {
                'application/json': {
                    'body': json.dumps(result, default=decimal_default)
                }
            }
        }
    }

def analyze_markets():
    """Retrieve and analyze latest market data"""
    try:
        # Get latest market data from S3
        today = datetime.now().strftime('%Y-%m-%d')
        key = f"market-data/{today}.json"
        
        response = s3.get_object(Bucket=BUCKET_NAME, Key=key)
        market_data = json.loads(response['Body'].read())
        
        analysis = {
            'timestamp': market_data['timestamp'],
            'date': market_data['date'],
            'summary': {}
        }
        
        for region, data in market_data['markets'].items():
            if 'error' not in data:
                analysis['summary'][region] = {
                    'symbol': data['symbol'],
                    'price': data['price'],
                    'change_percent': round(data['change_percent'], 2),
                    'trend': 'UP' if data['change_percent'] > 0 else 'DOWN',
                    'currency': data['currency']
                }
        
        return {
            'status': 'success',
            'analysis': analysis
        }
        
    except Exception as e:
        return {'status': 'error', 'message': str(e)}

def get_portfolio():
    """Get current portfolio holdings"""
    try:
        response = PORTFOLIO_TABLE.scan()
        holdings = response.get('Items', [])
        
        # Initialize portfolio if empty
        if not holdings:
            PORTFOLIO_TABLE.put_item(Item={
                'asset_id': 'CASH',
                'quantity': Decimal(str(INITIAL_CASH)),
                'region': 'EUR',
                'last_updated': int(datetime.now().timestamp())
            })
            holdings = [{'asset_id': 'CASH', 'quantity': INITIAL_CASH, 'region': 'EUR'}]
        
        total_value = sum(float(h.get('quantity', 0)) * float(h.get('current_price', 1)) 
                         for h in holdings if h['asset_id'] != 'CASH')
        cash = next((float(h['quantity']) for h in holdings if h['asset_id'] == 'CASH'), 0)
        
        return {
            'status': 'success',
            'portfolio': {
                'holdings': [dict(h) for h in holdings],
                'cash': cash,
                'total_value': total_value + cash,
                'positions_count': len([h for h in holdings if h['asset_id'] != 'CASH'])
            }
        }
        
    except Exception as e:
        return {'status': 'error', 'message': str(e)}

def execute_trade(request_body):
    """Execute a simulated trade"""
    try:
        content = request_body.get('content', {})
        body = json.loads(content.get('application/json', {}).get('body', '{}'))
        
        action = body.get('action')
        symbol = body.get('symbol')
        quantity = float(body.get('quantity'))
        region = body.get('region')
        
        # Get current market price (simplified - use cached data)
        today = datetime.now().strftime('%Y-%m-%d')
        key = f"market-data/{today}.json"
        response = s3.get_object(Bucket=BUCKET_NAME, Key=key)
        market_data = json.loads(response['Body'].read())
        
        price = market_data['markets'][region]['price']
        trade_value = price * quantity
        
        # Get current cash
        cash_item = PORTFOLIO_TABLE.get_item(Key={'asset_id': 'CASH'})
        cash = float(cash_item.get('Item', {}).get('quantity', INITIAL_CASH))
        
        if action == 'BUY':
            if cash < trade_value:
                return {'status': 'error', 'message': 'Insufficient cash'}
            
            # Update cash
            PORTFOLIO_TABLE.update_item(
                Key={'asset_id': 'CASH'},
                UpdateExpression='SET quantity = quantity - :val',
                ExpressionAttributeValues={':val': Decimal(str(trade_value))}
            )
            
            # Update or create position
            PORTFOLIO_TABLE.update_item(
                Key={'asset_id': symbol},
                UpdateExpression='SET quantity = if_not_exists(quantity, :zero) + :qty, region = :region, current_price = :price, last_updated = :ts',
                ExpressionAttributeValues={
                    ':zero': Decimal('0'),
                    ':qty': Decimal(str(quantity)),
                    ':region': region,
                    ':price': Decimal(str(price)),
                    ':ts': int(datetime.now().timestamp())
                }
            )
            
        elif action == 'SELL':
            # Check if position exists
            position = PORTFOLIO_TABLE.get_item(Key={'asset_id': symbol})
            if 'Item' not in position or float(position['Item']['quantity']) < quantity:
                return {'status': 'error', 'message': 'Insufficient position'}
            
            # Update position
            PORTFOLIO_TABLE.update_item(
                Key={'asset_id': symbol},
                UpdateExpression='SET quantity = quantity - :qty, last_updated = :ts',
                ExpressionAttributeValues={
                    ':qty': Decimal(str(quantity)),
                    ':ts': int(datetime.now().timestamp())
                }
            )
            
            # Update cash
            PORTFOLIO_TABLE.update_item(
                Key={'asset_id': 'CASH'},
                UpdateExpression='SET quantity = quantity + :val',
                ExpressionAttributeValues={':val': Decimal(str(trade_value))}
            )
        
        # Record trade
        trade_id = str(uuid.uuid4())
        TRADES_TABLE.put_item(Item={
            'trade_id': trade_id,
            'timestamp': int(datetime.now().timestamp()),
            'action': action,
            'symbol': symbol,
            'quantity': Decimal(str(quantity)),
            'price': Decimal(str(price)),
            'value': Decimal(str(trade_value)),
            'region': region
        })
        
        return {
            'status': 'success',
            'trade': {
                'trade_id': trade_id,
                'action': action,
                'symbol': symbol,
                'quantity': quantity,
                'price': price,
                'value': trade_value
            }
        }
        
    except Exception as e:
        return {'status': 'error', 'message': str(e)}

def calculate_metrics():
    """Calculate portfolio performance metrics"""
    try:
        # Get all trades
        trades_response = TRADES_TABLE.scan()
        trades = trades_response.get('Items', [])
        
        # Get current portfolio
        portfolio_response = PORTFOLIO_TABLE.scan()
        holdings = portfolio_response.get('Items', [])
        
        cash = next((float(h['quantity']) for h in holdings if h['asset_id'] == 'CASH'), 0)
        positions_value = sum(float(h.get('quantity', 0)) * float(h.get('current_price', 0)) 
                             for h in holdings if h['asset_id'] != 'CASH')
        
        total_value = cash + positions_value
        total_return = ((total_value - INITIAL_CASH) / INITIAL_CASH) * 100
        
        return {
            'status': 'success',
            'metrics': {
                'initial_capital': INITIAL_CASH,
                'current_value': round(total_value, 2),
                'cash': round(cash, 2),
                'positions_value': round(positions_value, 2),
                'total_return_percent': round(total_return, 2),
                'total_trades': len(trades),
                'positions_count': len([h for h in holdings if h['asset_id'] != 'CASH'])
            }
        }
        
    except Exception as e:
        return {'status': 'error', 'message': str(e)}

def decimal_default(obj):
    if isinstance(obj, Decimal):
        return float(obj)
    raise TypeError
