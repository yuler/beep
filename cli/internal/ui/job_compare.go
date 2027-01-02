package ui

import (
	"fmt"
	"strings"

	"beep/internal/client"
	"beep/internal/workspace"
)

type SyncStatus string

const (
	StatusSynced     SyncStatus = "synced"
	StatusModified   SyncStatus = "modified"
	StatusLocalOnly  SyncStatus = "local only"
	StatusRemoteOnly SyncStatus = "remote only"
)

type JobCompareItem struct {
	ID        string
	Slug      string
	Status    SyncStatus
	LocalJob  *workspace.LocalJob
	ServerJob *client.ServerJob
	Diffs     []string
}

func CompareJob(slug string, lj *workspace.LocalJob, sj *client.ServerJob) JobCompareItem {
	id := ""
	if lj != nil && lj.ID != "" {
		id = lj.ID
	} else if sj != nil && sj.ID != "" {
		id = sj.ID
	}

	item := JobCompareItem{
		ID:        id,
		Slug:      slug,
		LocalJob:  lj,
		ServerJob: sj,
	}

	if lj != nil && sj == nil {
		item.Status = StatusLocalOnly
		return item
	}
	if lj == nil && sj != nil {
		item.Status = StatusRemoteOnly
		return item
	}
	if lj == nil && sj == nil {
		return item
	}

	serverDesc := ""
	if sj.Config != nil {
		if d, ok := sj.Config["description"].(string); ok {
			serverDesc = d
		}
	}

	var diffs []string
	if lj.ID != "" && sj.ID != "" && lj.ID != sj.ID {
		diffs = append(diffs, fmt.Sprintf("id: local %q != server %q", lj.ID, sj.ID))
	}
	if lj.Slug != "" && sj.Slug != "" && !strings.EqualFold(lj.Slug, sj.Slug) {
		diffs = append(diffs, fmt.Sprintf("slug: local %q != server %q", lj.Slug, sj.Slug))
	}
	if lj.Name != "" && sj.Name != "" && lj.Name != sj.Name {
		diffs = append(diffs, fmt.Sprintf("name: local %q != server %q", lj.Name, sj.Name))
	}
	if lj.Cron != "" && sj.Cron != "" && lj.Cron != sj.Cron {
		diffs = append(diffs, fmt.Sprintf("schedule: local %q != server %q", lj.Cron, sj.Cron))
	}
	ltz := lj.Timezone
	if ltz == "" {
		ltz = "UTC"
	}
	stz := sj.Timezone
	if stz == "" {
		stz = "UTC"
	}
	if !strings.EqualFold(ltz, stz) {
		diffs = append(diffs, fmt.Sprintf("timezone: local %q != server %q", ltz, stz))
	}
	lt := lj.TimeoutSeconds
	if lt <= 0 {
		lt = 30
	}
	st := sj.TimeoutSeconds
	if st <= 0 {
		st = 30
	}
	if lt != st {
		diffs = append(diffs, fmt.Sprintf("timeout: local %ds != server %ds", lt, st))
	}
	if lj.Description != "" && serverDesc != "" && lj.Description != serverDesc {
		diffs = append(diffs, fmt.Sprintf("description: local %q != server %q", lj.Description, serverDesc))
	}

	item.Diffs = diffs
	if len(diffs) > 0 {
		item.Status = StatusModified
	} else {
		item.Status = StatusSynced
	}
	return item
}

// PairJobs matches local and server jobs strictly by @id first (unique dimension),
// and only falls back to slug for local jobs without an assigned ID.
func PairJobs(localJobs []workspace.LocalJob, serverJobs []*client.ServerJob) []JobCompareItem {
	type localRef struct {
		job  workspace.LocalJob
		used bool
	}
	type serverRef struct {
		job  *client.ServerJob
		used bool
	}

	locals := make([]localRef, 0, len(localJobs))
	for _, lj := range localJobs {
		locals = append(locals, localRef{job: lj})
	}
	servers := make([]serverRef, 0, len(serverJobs))
	for _, sj := range serverJobs {
		if sj == nil {
			continue
		}
		servers = append(servers, serverRef{job: sj})
	}

	var items []JobCompareItem

	// Pass 1: Primary match strictly by @id (unique dimension).
	for i := range locals {
		if locals[i].job.ID == "" {
			continue
		}
		for j := range servers {
			if servers[j].used || servers[j].job.ID == "" {
				continue
			}
			if locals[i].job.ID == servers[j].job.ID {
				lj := locals[i].job
				sj := servers[j].job
				items = append(items, CompareJob(sj.Slug, &lj, sj))
				locals[i].used = true
				servers[j].used = true
				break
			}
		}
	}

	// Pass 2: Fallback match by slug only for remaining local jobs without an ID.
	for i := range locals {
		if locals[i].used || locals[i].job.ID != "" {
			continue
		}
		slug := strings.ToLower(locals[i].job.Slug)
		for j := range servers {
			if servers[j].used {
				continue
			}
			if strings.EqualFold(servers[j].job.Slug, slug) {
				lj := locals[i].job
				sj := servers[j].job
				items = append(items, CompareJob(slug, &lj, sj))
				locals[i].used = true
				servers[j].used = true
				break
			}
		}
	}

	// Pass 3: Remaining unmatched local jobs (local only).
	for i := range locals {
		if locals[i].used {
			continue
		}
		lj := locals[i].job
		items = append(items, CompareJob(lj.Slug, &lj, nil))
	}

	// Pass 4: Remaining unmatched server jobs (remote only).
	for j := range servers {
		if servers[j].used {
			continue
		}
		sj := servers[j].job
		items = append(items, CompareJob(sj.Slug, nil, sj))
	}

	return items
}
