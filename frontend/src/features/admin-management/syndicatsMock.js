// SIMULATION : données fictives en mémoire, en attendant l'API de T07.
// Elles sont remises à zéro à chaque rechargement de la page.
const regions = [
  { id: 1, name: 'Centre' },
  { id: 2, name: 'Littoral' },
  { id: 3, name: 'Ouest' },
]

const drivers = [
  { id: 101, first_name: 'Ali', last_name: 'Test', phone: '+237600000101', region_id: 1 },
  { id: 102, first_name: 'Brice', last_name: 'Test', phone: '+237600000102', region_id: 2 },
]

let nextId = 3
let syndicats = [
  { id: 1, name: 'Syndicat fictif Centre', region_id: 1, president: drivers[0] },
  { id: 2, name: 'Syndicat fictif Littoral', region_id: 2, president: null },
]

const withRegion = (s) => ({ ...s, region: regions.find((r) => r.id === s.region_id) })

// Même forme qu'une erreur 422 renvoyée par axios
function fail(field, message) {
  throw { response: { status: 422, data: { message, errors: { [field]: [message] } } } }
}

function checkRegion(regionId, ignoreId) {
  if (syndicats.some((s) => s.region_id === regionId && s.id !== ignoreId)) {
    fail('region_id', 'Cette région a déjà un syndicat.')
  }
}

export const mock = {
  async list() {
    return syndicats.map(withRegion)
  },
  async regions() {
    return regions
  },
  async create(values) {
    checkRegion(values.region_id)
    syndicats.push({ id: nextId++, president: null, ...values })
  },
  async update(id, values) {
    checkRegion(values.region_id, id)
    syndicats = syndicats.map((s) => (s.id === id ? { ...s, ...values } : s))
  },
  async remove(id) {
    syndicats = syndicats.filter((s) => s.id !== id)
  },
  async candidates(syndicatId) {
    const syndicat = syndicats.find((s) => s.id === syndicatId)
    return drivers.filter((d) => d.region_id === syndicat.region_id)
  },
  async setPresident(id, userId) {
    const president = drivers.find((d) => d.id === userId) ?? null
    syndicats = syndicats.map((s) => (s.id === id ? { ...s, president } : s))
  },
}