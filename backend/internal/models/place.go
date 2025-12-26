package models

import (
	"time"

	"github.com/uptrace/bun"
)

type Place struct {
	bun.BaseModel `bun:"table:places"`

	ID        int64     `bun:",pk,autoincrement" json:"id"`
	Name      string    `bun:",notnull" json:"name"`
	Category  string    `bun:",notnull" json:"category"`
	Address   string    `bun:",notnull" json:"address"`
	Notes     string    `bun:",nullzero" json:"notes,omitempty"`
	Rating    int       `bun:",notnull,default:0" json:"rating"`
	Lat       *float64  `bun:",nullzero" json:"lat,omitempty"`
	Lng       *float64  `bun:",nullzero" json:"lng,omitempty"`
	CreatedAt time.Time `bun:",notnull" json:"created_at"`
	UpdatedAt time.Time `bun:",notnull" json:"updated_at"`
}
