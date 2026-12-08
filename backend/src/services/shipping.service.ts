// Service pengiriman (pickup/ambil sendiri).
// RajaOngkir sudah dihapus — tidak ada perhitungan ongkir otomatis.
// Semua pesanan menggunakan metode pickup yang diatur langsung antara petani dan pembeli.

export interface ShippingOption {
  courier: string;
  service: string;
  cost: number;
  etd: string;
}

export const shippingService = {
  /**
   * Provider pengiriman otomatis (RajaOngkir) sudah tidak digunakan.
   * Selalu mengembalikan false agar UI tidak menampilkan opsi ekspedisi.
   */
  isProviderConfigured(): boolean {
    return false;
  },

  /**
   * Tidak ada pencarian kota — RajaOngkir dihapus.
   * Mengembalikan [] agar UI tidak menampilkan data kota.
   */
  async cities(_query: string): Promise<{ id: number; name: string; province: string }[]> {
    return [];
  },

  /**
   * Tidak ada perhitungan ongkir otomatis.
   * Mengembalikan [] agar UI tidak menampilkan opsi pengiriman.
   */
  async costs(_input: {
    origin: number;
    destination: number;
    weightGram: number;
    courier?: string;
  }): Promise<ShippingOption[]> {
    return [];
  },

  /**
   * Tidak ada harga yang dihitung otomatis.
   * Selalu mengembalikan null.
   */
  async quotedCost(_input: {
    origin: number;
    destination: number;
    weightGram: number;
    courier: string;
    service: string;
  }): Promise<number | null> {
    return null;
  },
};
