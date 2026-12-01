// RajaOngkir (Starter/Pro) adapter. No key => expedition is unavailable; never
// fabricate a rate. Set RAJAONGKIR_API_KEY and optionally RAJAONGKIR_BASE_URL.
const API_KEY = process.env.RAJAONGKIR_API_KEY;
const BASE_URL = (process.env.RAJAONGKIR_BASE_URL || 'https://api.rajaongkir.com/starter').replace(/\/$/, '');

export interface ShippingCity {
  id: number;
  name: string;
  province: string;
}

export interface ShippingOption {
  courier: string;
  service: string;
  cost: number;
  etd: string;
}

export const shippingService = {
  isProviderConfigured(): boolean {
    return !!API_KEY;
  },

  async cities(query: string): Promise<ShippingCity[]> {
    if (!API_KEY) return [];
    const url = `${BASE_URL}/city?q=${encodeURIComponent(query)}`;
    const res = await fetch(url, { headers: { key: API_KEY } });
    if (!res.ok) throw new Error(`RajaOngkir city request failed (${res.status})`);
    const body: any = await res.json();
    const results = body?.rajaongkir?.results ?? [];
    return results.map((row: any) => ({
      id: Number(row.city_id),
      name: String(row.city_name),
      province: String(row.province_name ?? row.province ?? ''),
    }));
  },

  /** Real cost only. Returns [] when origin/destination/weight are incomplete. */
  async costs(input: {
    origin: number;
    destination: number;
    weightGram: number;
    courier?: string;
  }): Promise<ShippingOption[]> {
    if (!API_KEY || !input.origin || !input.destination || input.weightGram <= 0) return [];
    const couriers = (input.courier || process.env.RAJAONGKIR_COURIERS || 'jne,tiki,pos')
      .split(',')
      .map((c) => c.trim().toLowerCase())
      .filter(Boolean);
    const options: ShippingOption[] = [];
    for (const courier of couriers) {
      const res = await fetch(`${BASE_URL}/cost`, {
        method: 'POST',
        headers: { key: API_KEY, 'Content-Type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
          origin: String(input.origin),
          destination: String(input.destination),
          weight: String(input.weightGram),
          courier,
        }).toString(),
      });
      if (!res.ok) throw new Error(`RajaOngkir cost request failed (${res.status})`);
      const body: any = await res.json();
      const results = body?.rajaongkir?.results ?? [];
      for (const result of results) {
        for (const service of result.costs ?? []) {
          for (const cost of service.cost ?? []) {
            options.push({
              courier: String(result.code ?? courier).toLowerCase(),
              service: String(service.service ?? ''),
              cost: Math.round(Number(cost.value)),
              etd: String(cost.etd ?? ''),
            });
          }
        }
      }
    }
    return options;
  },

  async quotedCost(input: {
    origin: number;
    destination: number;
    weightGram: number;
    courier: string;
    service: string;
  }): Promise<number | null> {
    if (!input.courier || !input.service) return null;
    const options = await this.costs(input);
    const match = options.find(
      (o) => o.courier === input.courier.toLowerCase() && o.service.toLowerCase() === input.service.toLowerCase()
    );
    return match ? match.cost : null;
  },
};
