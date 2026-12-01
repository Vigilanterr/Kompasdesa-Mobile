
export const SERVICE_FEE_RATE = 0.005;

/**
 * Hitung fee dari subtotal produk menggunakan pembulatan ke rupiah terdekat.
 * @param subtotalProduk Jumlah total produk dalam rupiah (tanpa ongkir).
 */
export function computeServiceFee(subtotalProduk: number): number {
  const raw = subtotalProduk * SERVICE_FEE_RATE;
  return Math.round(raw);
}
