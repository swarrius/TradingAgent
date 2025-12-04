import json
import os
import boto3
from datetime import datetime

lambda_client = boto3.client('lambda')
bedrock_agent = boto3.client('bedrock-agent-runtime')

MARKET_COLLECTOR_FUNCTION = os.environ['MARKET_COLLECTOR_FUNCTION']
BEDROCK_AGENT_ID = os.environ['BEDROCK_AGENT_ID']
BEDROCK_AGENT_ALIAS_ID = os.environ['BEDROCK_AGENT_ALIAS_ID']

def handler(event, context):
    """Orchestrate daily trading workflow"""
    
    print("Starting daily trading workflow...")
    
    # Step 1: Collect latest market data
    print("Collecting market data...")
    market_response = lambda_client.invoke(
        FunctionName=MARKET_COLLECTOR_FUNCTION,
        InvocationType='RequestResponse'
    )
    
    market_data = json.loads(market_response['Payload'].read())
    print(f"Market data collected: {market_data}")
    
    # Step 2: Invoke Bedrock Agent for trading decisions
    print("Invoking Bedrock Agent for trading analysis...")
    
    session_id = f"session-{datetime.now().strftime('%Y%m%d-%H%M%S')}"
    
    prompt = """
    Analyze today's market conditions and make trading decisions:
    
    1. First, analyze current market conditions across all regions
    2. Review the current portfolio state
    3. Based on your analysis, decide on any trades to execute
    4. Execute approved trades
    5. Calculate and report updated performance metrics
    
    Provide a summary of your decisions and reasoning.
    """
    
    try:
        response = bedrock_agent.invoke_agent(
            agentId=BEDROCK_AGENT_ID,
            agentAliasId=BEDROCK_AGENT_ALIAS_ID,
            sessionId=session_id,
            inputText=prompt
        )
        
        # Process streaming response
        agent_response = ""
        for event in response['completion']:
            if 'chunk' in event:
                chunk = event['chunk']
                if 'bytes' in chunk:
                    agent_response += chunk['bytes'].decode('utf-8')
        
        print(f"Agent response: {agent_response}")
        
        return {
            'statusCode': 200,
            'body': json.dumps({
                'message': 'Trading workflow completed',
                'session_id': session_id,
                'agent_response': agent_response,
                'timestamp': datetime.now().isoformat()
            })
        }
        
    except Exception as e:
        print(f"Error invoking agent: {str(e)}")
        return {
            'statusCode': 500,
            'body': json.dumps({
                'error': str(e)
            })
        }
