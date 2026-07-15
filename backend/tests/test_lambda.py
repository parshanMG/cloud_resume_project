import json
import sys
import os
import pytest
from unittest.mock import patch, MagicMock

# Make the backend directory importable
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..'))
import lambda_function


@pytest.fixture(autouse=True)
def set_env(monkeypatch):
    """Inject a dummy table name so os.environ lookups never fail."""
    monkeypatch.setenv('DYNAMODB_TABLE_NAME', 'test-visitor-count')


def _mock_table(count_value):
    """Helper: returns a mock DynamoDB table that responds with count_value."""
    mock_table = MagicMock()
    mock_table.update_item.return_value = {'Attributes': {'count': count_value}}
    return mock_table


@patch('lambda_function.dynamodb')
def test_returns_200_status_code(mock_dynamodb):
    mock_dynamodb.Table.return_value = _mock_table(1)
    response = lambda_function.lambda_handler({}, {})
    assert response['statusCode'] == 200


@patch('lambda_function.dynamodb')
def test_response_body_contains_count(mock_dynamodb):
    mock_dynamodb.Table.return_value = _mock_table(42)
    response = lambda_function.lambda_handler({}, {})
    body = json.loads(response['body'])
    assert body['count'] == 42


@patch('lambda_function.dynamodb')
def test_response_body_is_valid_json(mock_dynamodb):
    mock_dynamodb.Table.return_value = _mock_table(5)
    response = lambda_function.lambda_handler({}, {})
    json.loads(response['body'])


@patch('lambda_function.dynamodb')
def test_count_is_integer_not_decimal(mock_dynamodb):
    """boto3 returns Decimal from DynamoDB - Lambda must convert it to int."""
    from decimal import Decimal
    mock_dynamodb.Table.return_value = _mock_table(Decimal('7'))
    response = lambda_function.lambda_handler({}, {})
    body = json.loads(response['body'])
    assert isinstance(body['count'], int)


@patch('lambda_function.dynamodb')
def test_cors_header_is_present(mock_dynamodb):
    mock_dynamodb.Table.return_value = _mock_table(1)
    response = lambda_function.lambda_handler({}, {})
    assert 'Access-Control-Allow-Origin' in response['headers']


@patch('lambda_function.dynamodb')
def test_content_type_is_json(mock_dynamodb):
    mock_dynamodb.Table.return_value = _mock_table(1)
    response = lambda_function.lambda_handler({}, {})
    assert response['headers']['Content-Type'] == 'application/json'


@patch('lambda_function.dynamodb')
def test_response_has_required_keys(mock_dynamodb):
    mock_dynamodb.Table.return_value = _mock_table(1)
    response = lambda_function.lambda_handler({}, {})
    assert {'statusCode', 'headers', 'body'}.issubset(response.keys())


@patch('lambda_function.dynamodb')
def test_correct_table_name_is_used(mock_dynamodb):
    mock_dynamodb.Table.return_value = _mock_table(1)
    lambda_function.lambda_handler({}, {})
    mock_dynamodb.Table.assert_called_once_with('test-visitor-count')


@patch('lambda_function.dynamodb')
def test_update_targets_correct_item_key(mock_dynamodb):
    mock_table = _mock_table(1)
    mock_dynamodb.Table.return_value = mock_table
    lambda_function.lambda_handler({}, {})
    call_kwargs = mock_table.update_item.call_args[1]
    assert call_kwargs['Key'] == {'id': 'visitor_count'}


@patch('lambda_function.dynamodb')
def test_update_uses_atomic_add_expression(mock_dynamodb):
    """ADD is required for atomic increments - SET would lose concurrent updates."""
    mock_table = _mock_table(1)
    mock_dynamodb.Table.return_value = mock_table
    lambda_function.lambda_handler({}, {})
    call_kwargs = mock_table.update_item.call_args[1]
    assert 'ADD' in call_kwargs['UpdateExpression']
