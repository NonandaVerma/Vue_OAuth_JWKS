// Axios interceptor to include Authorization bearer for api calls
import axios from "axios";
import { getToken, clearToken } from "@/auth/token";

const api = axios.create({
  baseURL: "http://127.0.0.1:61921/api",
  withCredentials: false,
});

// rqst intercpetor - adds auth header to api
api.interceptors.request.use((config) => {
  const token = getToken();
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

// res intercpetor - for expired and invalid tokens
api.interceptors.response.use(
  (response) => response,
  (error) => {
    if (error.response?.status === 401 && !error.config?.url?.includes("/identity/token")) {
      clearToken();
    }
    return Promise.reject(error);
  },
);

export default api;
