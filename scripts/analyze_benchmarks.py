import os
import glob
import json
import csv
import math

LOGS_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "Logs")

def load_all_data():
    all_results = []
    csv_files = glob.glob(os.path.join(LOGS_DIR, "**", "*.csv"), recursive=True)
    
    for f in csv_files:
        with open(f, 'r', encoding='utf-8') as csvfile:
            reader = csv.DictReader(csvfile)
            for row in reader:
                try:
                    all_results.append({
                        'test_id': row['test_id'],
                        'model_name': row['model_name'],
                        'backend': row['backend'],
                        'iteration': int(row['iteration']),
                        'network_state': row['network_state'],
                        'prefill_latency_ms': float(row['prefill_latency_ms']),
                        'decode_latency_ms': float(row['decode_latency_ms']),
                        'total_tokens': int(row['total_tokens']),
                        'avg_voltage_mv': float(row['avg_voltage_mv']),
                        'avg_current_ua': float(row['avg_current_ua']),
                        'total_energy_joules': float(row['total_energy_joules']),
                        'carbon_gco2e': float(row['carbon_gco2e']),
                        'timestamp': row['timestamp'],
                        'is_warmup': int(row['is_warmup']) == 1,
                    })
                except Exception as e:
                    pass
    return all_results

def compute_percentiles(values):
    if not values:
        return 0.0, 0.0, 0.0
    sorted_v = sorted(values)
    n = len(sorted_v)
    p50 = sorted_v[int(n * 0.50)]
    p95 = sorted_v[min(int(n * 0.95), n - 1)]
    p99 = sorted_v[min(int(n * 0.99), n - 1)]
    return p50, p95, p99

def compute_stats(values):
    if not values:
        return 0.0, 0.0, 0.0, 0.0
    mean = sum(values) / len(values)
    variance = sum((x - mean) ** 2 for x in values) / (len(values) - 1) if len(values) > 1 else 0.0
    std_dev = math.sqrt(variance)
    ci95 = 1.96 * (std_dev / math.sqrt(len(values))) if len(values) > 1 else 0.0
    return mean, std_dev, ci95, len(values)

def analyze():
    data = load_all_data()
    print(f"Loaded total of {len(data)} iteration logs across all sweeps.\n")
    
    # Filter out warmup runs (N=0) for valid statistical evaluation
    valid_data = [d for d in data if not d['is_warmup']]
    
    # Group by (model_name, network_state)
    groups = {}
    for d in valid_data:
        key = (d['model_name'], d['network_state'])
        if key not in groups:
            groups[key] = []
        groups[key].append(d)
        
    print(f"{'Model':<16} | {'Network':<18} | {'N':<3} | {'Mean Lat (ms)':<14} | {'p50 (ms)':<9} | {'p95 (ms)':<9} | {'p99 (ms)':<9} | {'Energy/Tok (mJ)':<15} | {'Active W':<9}")
    print("-" * 125)
    
    summary_table = []
    
    for (model, net), rows in sorted(groups.items()):
        total_latencies = [r['prefill_latency_ms'] + r['decode_latency_ms'] for r in rows]
        prefill_latencies = [r['prefill_latency_ms'] for r in rows]
        decode_latencies = [r['decode_latency_ms'] for r in rows]
        energies_mj_per_tok = [
            (r['total_energy_joules'] * 1000.0) / max(1, r['total_tokens'])
            for r in rows
        ]
        active_powers_w = [
            (r['avg_current_ua'] * r['avg_voltage_mv']) / 1e9
            for r in rows
        ]
        
        mean_lat, std_lat, ci_lat, n = compute_stats(total_latencies)
        p50, p95, p99 = compute_percentiles(total_latencies)
        mean_e, std_e, ci_e, _ = compute_stats(energies_mj_per_tok)
        mean_p, _, _, _ = compute_stats(active_powers_w)
        
        print(f"{model:<16} | {net:<18} | {n:<3} | {mean_lat:6.1f} ± {ci_lat:<5.1f} | {p50:6.1f}  | {p95:6.1f}  | {p99:6.1f}  | {mean_e:6.2f} ± {ci_e:<5.2f} | {mean_p:5.2f} W")
        
        summary_table.append({
            'model': model,
            'network': net,
            'n': n,
            'mean_lat': mean_lat,
            'ci_lat': ci_lat,
            'p50': p50,
            'p95': p95,
            'p99': p99,
            'mean_energy_mj': mean_e,
            'ci_energy_mj': ci_e,
            'mean_power_w': mean_p
        })
        
    return summary_table

if __name__ == '__main__':
    analyze()
