--!strict
-- Regras da trava de sessão (puro; tempo injetado). Registro: { jobId: string?, lockedAt: number }.
local DataConfig = require("./Config/Data")

export type Record = { jobId: string?, lockedAt: number }

local SessionLock = {}

-- Devolve true e grava a trava no registro se livre, expirada ou do mesmo jobId.
function SessionLock.tryAcquire(record: Record, jobId: string, now: number): boolean
	local owner = record.jobId
	if owner == nil or owner == jobId or now - record.lockedAt > DataConfig.LockTimeout then
		record.jobId = jobId
		record.lockedAt = now
		return true
	end
	return false
end

function SessionLock.release(record: Record, jobId: string): boolean
	if record.jobId == jobId then
		record.jobId = nil
		return true
	end
	return false
end

return SessionLock
