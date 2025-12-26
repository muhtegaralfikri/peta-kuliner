package main

import (
	"log"
	"os"

	"github.com/gin-gonic/gin"
	"github.com/joho/godotenv"
	"peta-kuliner/backend/internal/db"
	"peta-kuliner/backend/internal/handlers"
)

func main() {
	_ = godotenv.Load()

	dsn := os.Getenv("DATABASE_URL")
	if dsn == "" {
		log.Fatal("DATABASE_URL is required")
	}

	conn := db.New(dsn)
	defer conn.Close()

	router := gin.Default()
	handler := handlers.New(conn)
	router.GET("/health", handlers.Health)
	router.GET("/places", handler.ListPlaces)
	router.GET("/places/:id", handler.GetPlace)
	router.POST("/places", handler.CreatePlace)
	router.PUT("/places/:id", handler.UpdatePlace)
	router.DELETE("/places/:id", handler.DeletePlace)

	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	if err := router.Run(":" + port); err != nil {
		log.Fatal(err)
	}
}
