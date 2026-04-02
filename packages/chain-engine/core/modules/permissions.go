package modules

// PermissionMode represents the chain's access control mode
type PermissionMode int

const (
	PermissionOpen      PermissionMode = 0
	PermissionAllowlist PermissionMode = 1
	PermissionKYC       PermissionMode = 2
)

// Permissions holds the Go-side permissions state
type Permissions struct {
	Mode PermissionMode `json:"mode"`
}

// NewPermissions creates a permissions config from mode string
func NewPermissions(mode string) *Permissions {
	p := &Permissions{}
	switch mode {
	case "allowlist":
		p.Mode = PermissionAllowlist
	case "kyc":
		p.Mode = PermissionKYC
	default:
		p.Mode = PermissionOpen
	}
	return p
}
