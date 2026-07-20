// Visitor counter
// __API_GATEWAY_URL__ is a placeholder that gets replaced with the real
// API Gateway URL during the frontend CI/CD deploy step (see frontend.yml).
const API_URL = '__API_GATEWAY_URL__';

async function updateVisitorCount() {
  try {
    const response = await fetch(API_URL);
    const data = await response.json();
    document.getElementById('visitor-count').textContent = data.count;
  } catch (error) {
    console.error('Error fetching visitor count:', error);
  }
}

document.addEventListener('DOMContentLoaded', updateVisitorCount);

updateVisitorCount();
