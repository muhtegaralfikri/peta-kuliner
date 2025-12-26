package handlers

import (
	"context"
	"database/sql"
	"errors"
	"net/http"
	"strconv"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/uptrace/bun"
	"peta-kuliner/backend/internal/models"
)

type Handler struct {
	db *bun.DB
}

func New(db *bun.DB) *Handler {
	return &Handler{db: db}
}

type PlaceInput struct {
	Name     string   `json:"name"`
	Category string   `json:"category"`
	Address  string   `json:"address"`
	Notes    string   `json:"notes"`
	Rating   int      `json:"rating"`
	Lat      *float64 `json:"lat"`
	Lng      *float64 `json:"lng"`
}

func (h *Handler) ListPlaces(c *gin.Context) {
	limit := parseQueryInt(c, "limit", 100)
	offset := parseQueryInt(c, "offset", 0)

	places := make([]models.Place, 0)
	err := h.db.NewSelect().
		Model(&places).
		OrderExpr("id DESC").
		Limit(limit).
		Offset(offset).
		Scan(context.Background())
	if err != nil {
		writeError(c, http.StatusInternalServerError, "failed to list places")
		return
	}

	c.JSON(http.StatusOK, places)
}

func (h *Handler) GetPlace(c *gin.Context) {
	id, err := parseID(c.Param("id"))
	if err != nil {
		writeError(c, http.StatusBadRequest, "invalid id")
		return
	}

	place := new(models.Place)
	err = h.db.NewSelect().
		Model(place).
		Where("id = ?", id).
		Scan(context.Background())
	if errors.Is(err, sql.ErrNoRows) {
		writeError(c, http.StatusNotFound, "place not found")
		return
	}
	if err != nil {
		writeError(c, http.StatusInternalServerError, "failed to fetch place")
		return
	}

	c.JSON(http.StatusOK, place)
}

func (h *Handler) CreatePlace(c *gin.Context) {
	var input PlaceInput
	if err := c.ShouldBindJSON(&input); err != nil {
		writeError(c, http.StatusBadRequest, "invalid payload")
		return
	}
	if err := validatePlaceInput(input); err != nil {
		writeError(c, http.StatusBadRequest, err.Error())
		return
	}

	now := time.Now()
	place := &models.Place{
		Name:      input.Name,
		Category:  input.Category,
		Address:   input.Address,
		Notes:     input.Notes,
		Rating:    input.Rating,
		Lat:       input.Lat,
		Lng:       input.Lng,
		CreatedAt: now,
		UpdatedAt: now,
	}

	err := h.db.NewInsert().Model(place).Returning("*").Scan(context.Background())
	if err != nil {
		writeError(c, http.StatusInternalServerError, "failed to create place")
		return
	}

	c.JSON(http.StatusCreated, place)
}

func (h *Handler) UpdatePlace(c *gin.Context) {
	id, err := parseID(c.Param("id"))
	if err != nil {
		writeError(c, http.StatusBadRequest, "invalid id")
		return
	}

	var input PlaceInput
	if err := c.ShouldBindJSON(&input); err != nil {
		writeError(c, http.StatusBadRequest, "invalid payload")
		return
	}
	if err := validatePlaceInput(input); err != nil {
		writeError(c, http.StatusBadRequest, err.Error())
		return
	}

	place := &models.Place{
		ID:        id,
		Name:      input.Name,
		Category:  input.Category,
		Address:   input.Address,
		Notes:     input.Notes,
		Rating:    input.Rating,
		Lat:       input.Lat,
		Lng:       input.Lng,
		UpdatedAt: time.Now(),
	}

	err = h.db.NewUpdate().
		Model(place).
		Column("name", "category", "address", "notes", "rating", "lat", "lng", "updated_at").
		Where("id = ?", id).
		Returning("*").
		Scan(context.Background())
	if errors.Is(err, sql.ErrNoRows) {
		writeError(c, http.StatusNotFound, "place not found")
		return
	}
	if err != nil {
		writeError(c, http.StatusInternalServerError, "failed to update place")
		return
	}

	c.JSON(http.StatusOK, place)
}

func (h *Handler) DeletePlace(c *gin.Context) {
	id, err := parseID(c.Param("id"))
	if err != nil {
		writeError(c, http.StatusBadRequest, "invalid id")
		return
	}

	res, err := h.db.NewDelete().
		Model((*models.Place)(nil)).
		Where("id = ?", id).
		Exec(context.Background())
	if err != nil {
		writeError(c, http.StatusInternalServerError, "failed to delete place")
		return
	}

	rows, _ := res.RowsAffected()
	if rows == 0 {
		writeError(c, http.StatusNotFound, "place not found")
		return
	}

	c.Status(http.StatusNoContent)
}

func writeError(c *gin.Context, code int, message string) {
	c.JSON(code, gin.H{"error": message})
}

func parseID(raw string) (int64, error) {
	return strconv.ParseInt(raw, 10, 64)
}

func parseQueryInt(c *gin.Context, key string, fallback int) int {
	raw := c.Query(key)
	if raw == "" {
		return fallback
	}
	value, err := strconv.Atoi(raw)
	if err != nil || value < 0 {
		return fallback
	}
	return value
}

func validatePlaceInput(input PlaceInput) error {
	if input.Name == "" {
		return newValidationError("name is required")
	}
	if input.Category == "" {
		return newValidationError("category is required")
	}
	if input.Address == "" {
		return newValidationError("address is required")
	}
	if input.Rating < 0 || input.Rating > 5 {
		return newValidationError("rating must be between 0 and 5")
	}
	return nil
}

type validationError struct {
	message string
}

func newValidationError(message string) error {
	return validationError{message: message}
}

func (e validationError) Error() string {
	return e.message
}
