// Local development uses VITE_API_BASE_URL.
// Production uses relative API paths through the AWS load balancer.

const API_BASE_URL = import.meta.env.VITE_API_BASE_URL || '';

export default API_BASE_URL;
