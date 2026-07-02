
#node version 22 slim image

FROM node:22-bookworm-slim

#Choosing the working directory of the container
WORKDIR /app


#Copying the package.json to /app 
COPY /src/package*.json ./

#Installing required dependencies
RUN npm ci

#Copying the rest of the application 
COPY . .

#Enabling the port 3000 
EXPOSE 3000 

#Starting the application 
ENTRYPOINT ["node","src/server.js"]





