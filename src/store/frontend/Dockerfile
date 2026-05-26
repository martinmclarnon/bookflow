# Use official Node.js LTS version as base image
FROM node:24 AS build-stage

# Set working directory
WORKDIR /app

# Copy package.json and package-lock.json
COPY package*.json ./

# Install dependencies
RUN npm install
RUN npm install axios --save

# Copy the rest of the application (includes .env defaults)
COPY . .

# Build the Vue app
RUN npm run build

# Production stage
FROM nginx:1.30-alpine as production-stage

# Copy build output from build-stage to NGINX HTML directory
COPY --from=build-stage /app/dist /usr/share/nginx/html

# Expose port 80
EXPOSE 80

# Start NGINX server
CMD ["nginx", "-g", "daemon off;"]
