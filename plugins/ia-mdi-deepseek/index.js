/**
 * IA MDI skill provider for DeepSeek Harness.
 * Registers the bundled IA MDI skills with ctx.skills.
 * MCP servers are contributed by cordis.patch.yml.
 */
import { readFile } from 'node:fs/promises'
import path from 'node:path'
import { fileURLToPath } from 'node:url'

export const name = 'ia-mdi-deepseek'
export const inject = ['skills']

const PROVIDER_NAME = 'ia-mdi'
const SKILLS_DIR = fileURLToPath(new URL('./skills/', import.meta.url))
const SKILL_NAMES = [
  'ia-mdi',
  'impulsoerp',
  'google-workspace',
  'calendario-correo',
  'archivos-navegador',
  'comprobar-ia-mdi',
]
const INVOCATION = { modelInvocable: true, userInvocable: true }
const RANK = 600

function parseSkill(raw, fallbackName) {
  const match = raw.match(/^---\r?\n([\s\S]*?)\r?\n---\r?\n?([\s\S]*)$/)
  let name = fallbackName
  let description = ''
  let content = raw.trim()
  if (match) {
    for (const line of match[1].split(/\r?\n/)) {
      const colon = line.indexOf(':')
      if (colon <= 0) continue
      const key = line.slice(0, colon).trim()
      const value = line.slice(colon + 1).trim().replace(/^['"]|['"]$/g, '')
      if (key === 'name' && value) name = value
      if (key === 'description' && value) description = value
    }
    content = match[2].trim()
  }
  return { name, description, content }
}

async function readSkill(name) {
  const file = path.join(SKILLS_DIR, name, 'SKILL.md')
  const raw = await readFile(file, 'utf8')
  return { ...parseSkill(raw, name), file, dir: path.dirname(file) }
}

const provider = {
  name: PROVIDER_NAME,
  async list() {
    const entries = await Promise.all(SKILL_NAMES.map(async (skillDir) => {
      const skill = await readSkill(skillDir)
      return {
        name: skill.name,
        description: skill.description,
        invocation: INVOCATION,
        provider: PROVIDER_NAME,
        source: 'bundled',
        resourceBase: { kind: 'directory', path: skill.dir },
        rank: RANK,
        locator: skillDir,
      }
    }))
    return entries
  },
  async get(candidate) {
    const skillDir = typeof candidate.locator === 'string' ? candidate.locator : candidate.name
    const skill = await readSkill(skillDir)
    return {
      name: skill.name,
      description: skill.description,
      invocation: INVOCATION,
      provider: PROVIDER_NAME,
      source: 'bundled',
      resourceBase: { kind: 'directory', path: skill.dir },
      content: skill.content,
    }
  },
}

export function apply(ctx) {
  ctx.skills.registerProvider(() => provider)
}
