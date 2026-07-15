import json
import os
import boto3

dynamodb = boto3.resource('dynamodb')


def lambda_handler(event, context):
    table = dynamodb.Table(os.environ['DYNAMODB_TABLE_NAME'])

    # Atomically increment the counter and return the new value.
    # ADD is used instead of SET so concurrent requests don't overwrite each other.
    # ExpressionAttributeNames is required because 'count' is a DynamoDB reserved word.
    response = table.update_item(
        Key={'id': 'visitor_count'},
        UpdateExpression='ADD #count :increment',
        ExpressionAttributeNames={'#count': 'count'},
        ExpressionAttributeValues={':increment': 1},
        ReturnValues='UPDATED_NEW'
    )

    # boto3 returns DynamoDB numbers as Decimal - cast to int for JSON serialisation
    count = int(response['Attributes']['count'])

    return {
        'statusCode': 200,
        'headers': {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*'
        },
        'body': json.dumps({'count': count})
    }
