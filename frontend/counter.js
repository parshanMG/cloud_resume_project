// Visitor counter — to be implemented in the JS step of the challenge
async function updateVisitorCount() {
  try {
    const response = await fetch('https://<API_GATEWAY_URL>/visitor-count');
    const data = await response.json();
    document.getElementById('visitor-count').textContent = data.count;
  } catch (error) {
    console.error('Error fetching visitor count:', error);
  }
}
updateVisitorCount();
