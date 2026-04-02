package modules

// GovernanceMode represents the chain's governance mode
type GovernanceMode int

const (
	GovernanceSingleAdmin GovernanceMode = 0
	GovernanceMultisig    GovernanceMode = 1
	GovernanceTokenVote   GovernanceMode = 2
)

// Governance holds the Go-side governance state
type Governance struct {
	Mode  GovernanceMode `json:"mode"`
	Admin string         `json:"admin"`
}

// NewGovernance creates a governance config
func NewGovernance(mode string, admin string) *Governance {
	g := &Governance{Admin: admin}
	switch mode {
	case "multisig":
		g.Mode = GovernanceMultisig
	case "token_vote":
		g.Mode = GovernanceTokenVote
	default:
		g.Mode = GovernanceSingleAdmin
	}
	return g
}
