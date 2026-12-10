--!strict
local H = require("./harness")
local SessionLock = require("../src/shared/SessionLock")
local DataConfig = require("../src/shared/Config/Data")

H.describe("SessionLock", function()
	H.it("AC-4 adquire registro livre (jobId nil)", function()
		local r = { jobId = nil, lockedAt = 0 }
		H.expect(SessionLock.tryAcquire(r, "A", 100)).toBe(true)
		H.expect(r.jobId).toBe("A")
		H.expect(r.lockedAt).toBe(100)
	end)

	H.it("AC-4 recusa trava de outro jobId dentro do LockTimeout", function()
		local r = { jobId = "A", lockedAt = 100 }
		H.expect(SessionLock.tryAcquire(r, "B", 100)).toBe(false)
		H.expect(SessionLock.tryAcquire(r, "B", 100 + DataConfig.LockTimeout - 1)).toBe(false)
		H.expect(r.jobId).toBe("A")
		H.expect(r.lockedAt).toBe(100)
	end)

	H.it("AC-4 no limite exato do LockTimeout a trava ainda vale (expira só após)", function()
		local r = { jobId = "A", lockedAt = 100 }
		H.expect(SessionLock.tryAcquire(r, "B", 100 + DataConfig.LockTimeout)).toBe(false)
		H.expect(r.jobId).toBe("A")
	end)

	H.it("AC-4 adquire trava expirada (> LockTimeout)", function()
		local r = { jobId = "A", lockedAt = 100 }
		H.expect(SessionLock.tryAcquire(r, "B", 100 + DataConfig.LockTimeout + 1)).toBe(true)
		H.expect(r.jobId).toBe("B")
		H.expect(r.lockedAt).toBe(100 + DataConfig.LockTimeout + 1)
	end)

	H.it("AC-4 LockTimeout do Config é 600 s", function()
		H.expect(DataConfig.LockTimeout).toBe(600)
	end)

	H.it("AC-4 mesmo jobId renova a trava (atualiza lockedAt)", function()
		local r = { jobId = "A", lockedAt = 100 }
		H.expect(SessionLock.tryAcquire(r, "A", 500)).toBe(true)
		H.expect(r.jobId).toBe("A")
		H.expect(r.lockedAt).toBe(500)
	end)

	H.it("AC-4 mesmo jobId renova mesmo com trava vencida", function()
		local r = { jobId = "A", lockedAt = 0 }
		H.expect(SessionLock.tryAcquire(r, "A", DataConfig.LockTimeout * 10)).toBe(true)
		H.expect(r.lockedAt).toBe(DataConfig.LockTimeout * 10)
	end)

	H.it("AC-4 tempo zero e registro livre adquire", function()
		local r = { jobId = nil, lockedAt = 0 }
		H.expect(SessionLock.tryAcquire(r, "A", 0)).toBe(true)
		H.expect(r.lockedAt).toBe(0)
	end)

	H.it("AC-5 release libera quando o jobId é o dono", function()
		local r = { jobId = "A", lockedAt = 100 }
		H.expect(SessionLock.release(r, "A")).toBe(true)
		H.expect(r.jobId).toBeNil()
	end)

	H.it("AC-5 release não libera trava de outro jobId", function()
		local r = { jobId = "A", lockedAt = 100 }
		H.expect(SessionLock.release(r, "B")).toBe(false)
		H.expect(r.jobId).toBe("A")
		H.expect(r.lockedAt).toBe(100)
	end)

	H.it("AC-5 release em registro livre devolve false e não altera nada", function()
		local r = { jobId = nil, lockedAt = 7 }
		H.expect(SessionLock.release(r, "A")).toBe(false)
		H.expect(r.jobId).toBeNil()
		H.expect(r.lockedAt).toBe(7)
	end)

	H.it("AC-5 após release, outro servidor consegue adquirir", function()
		local r = { jobId = nil, lockedAt = 0 }
		SessionLock.tryAcquire(r, "A", 10)
		SessionLock.release(r, "A")
		H.expect(SessionLock.tryAcquire(r, "B", 11)).toBe(true)
		H.expect(r.jobId).toBe("B")
	end)
end)

return nil
