import os
import glob
import csv
import math
import numpy as np
import matplotlib.pyplot as plt

# Set IEEE-compatible styling
plt.rcParams.update({
    'font.size': 11,
    'axes.labelsize': 12,
    'axes.titlesize': 13,
    'xtick.labelsize': 11,
    'ytick.labelsize': 11,
    'legend.fontsize': 10,
    'figure.titlesize': 14,
    'font.family': 'sans-serif',
    'figure.autolayout': True,
    'axes.grid': True,
    'grid.alpha': 0.3,
    'grid.linestyle': '--',
})

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOGS_DIR = os.path.join(BASE_DIR, "Logs")
OUTPUT_DIR = os.path.join(BASE_DIR, "Dissertation_Paper_Template - LATEX")

def load_data():
    all_results = []
    csv_files = glob.glob(os.path.join(LOGS_DIR, "**", "*.csv"), recursive=True)
    for f in csv_files:
        with open(f, 'r', encoding='utf-8') as csvfile:
            reader = csv.DictReader(csvfile)
            for row in reader:
                try:
                    all_results.append({
                        'model_name': row['model_name'],
                        'network_state': row['network_state'],
                        'prefill_latency_ms': float(row['prefill_latency_ms']),
                        'decode_latency_ms': float(row['decode_latency_ms']),
                        'total_tokens': int(row['total_tokens']),
                        'total_energy_joules': float(row['total_energy_joules']),
                        'avg_voltage_mv': float(row['avg_voltage_mv']),
                        'avg_current_ua': float(row['avg_current_ua']),
                        'is_warmup': int(row['is_warmup']) == 1,
                    })
                except Exception:
                    pass
    return [d for d in all_results if not d['is_warmup']]

def plot_all():
    data = load_data()
    models = ['Qwen2.5-1.5B', 'Gemma2-2B', 'RedPajama-3B']
    networks = ['Flight Mode', 'Wi-Fi Active', '5G / Cellular Active']
    net_labels = ['Flight Mode', 'Wi-Fi', '5G Cellular']
    
    # 1. Figure 1: Energy per Token across Models and Networks (Bar Chart with 95% CI Error Bars)
    fig, ax = plt.subplots(figsize=(7, 4.2), dpi=300)
    bar_width = 0.25
    x = np.arange(len(models))
    colors = ['#10B981', '#06B6D4', '#6366F1']
    
    for i, (net, color, lbl) in enumerate(zip(networks, colors, net_labels)):
        means = []
        errors = []
        for m in models:
            subset = [d for d in data if d['model_name'] == m and d['network_state'] == net]
            energies = [(d['total_energy_joules'] * 1000.0) / max(1, d['total_tokens']) for d in subset]
            if energies:
                mean = np.mean(energies)
                ci95 = 1.96 * (np.std(energies, ddof=1) / np.sqrt(len(energies))) if len(energies) > 1 else 0
                means.append(mean)
                errors.append(ci95)
            else:
                means.append(0)
                errors.append(0)
                
        offset = (i - 1) * bar_width
        bars = ax.bar(x + offset, means, bar_width, yerr=errors, capsize=4, label=lbl, color=color, edgecolor='#1E293B', linewidth=1.2)
        
        for bar in bars:
            height = bar.get_height()
            if height > 0:
                ax.annotate(f'{height:.1f}',
                            xy=(bar.get_x() + bar.get_width() / 2, height),
                            xytext=(0, 5),
                            textcoords="offset points",
                            ha='center', va='bottom', fontsize=8, fontweight='bold')

    ax.set_ylabel('Energy per Token (mJ / token)', fontweight='bold')
    ax.set_title('Differential Energy per Token ($E_{AI}$) across Models & Networks', fontweight='bold', pad=12)
    ax.set_xticks(x)
    ax.set_xticklabels(models, fontweight='bold')
    ax.legend(title="Network Profile", loc='upper left', framealpha=0.9)
    ax.set_ylim(0, 55)
    
    fig1_path = os.path.join(OUTPUT_DIR, "fig_energy_scaling.png")
    fig.savefig(fig1_path)
    fig.savefig(os.path.join(OUTPUT_DIR, "fig_energy_scaling.pdf"))
    plt.close(fig)
    print(f"Saved: {fig1_path}")

    # 2. Figure 2: Tail Latency Percentiles (p50, p95, p99)
    fig, ax = plt.subplots(figsize=(7, 4.2), dpi=300)
    bar_width = 0.25
    percentiles = ['p50 (Median)', 'p95 (Tail)', 'p99 (Extreme)']
    p_colors = ['#0EA5E9', '#F59E0B', '#EF4444']
    
    for i, (p_name, color) in enumerate(zip(percentiles, p_colors)):
        p_vals = []
        for m in models:
            subset = [d for d in data if d['model_name'] == m]
            lats = sorted([d['prefill_latency_ms'] + d['decode_latency_ms'] for d in subset])
            n = len(lats)
            if n > 0:
                if i == 0: val = lats[int(n * 0.50)]
                elif i == 1: val = lats[min(int(n * 0.95), n - 1)]
                else: val = lats[min(int(n * 0.99), n - 1)]
                p_vals.append(val)
            else:
                p_vals.append(0)
                
        offset = (i - 1) * bar_width
        bars = ax.bar(x + offset, p_vals, bar_width, label=p_name, color=color, edgecolor='#1E293B', linewidth=1.2)
        
        for bar in bars:
            height = bar.get_height()
            if height > 0:
                ax.annotate(f'{int(height)}ms',
                            xy=(bar.get_x() + bar.get_width() / 2, height),
                            xytext=(0, 5),
                            textcoords="offset points",
                            ha='center', va='bottom', fontsize=8, fontweight='bold')

    ax.set_ylabel('Total Loop Latency (ms)', fontweight='bold')
    ax.set_title('Tail Latency Distribution ($p_{50}, p_{95}, p_{99}$) across Model Parameter Scales', fontweight='bold', pad=12)
    ax.set_xticks(x)
    ax.set_xticklabels(models, fontweight='bold')
    ax.legend(title="Percentile Spread", loc='upper left', framealpha=0.9)
    ax.set_ylim(0, 4200)
    
    fig2_path = os.path.join(OUTPUT_DIR, "fig_tail_latencies.png")
    fig.savefig(fig2_path)
    fig.savefig(os.path.join(OUTPUT_DIR, "fig_tail_latencies.pdf"))
    plt.close(fig)
    print(f"Saved: {fig2_path}")

    # 3. Figure 3: Parameter Size vs Energy & Latency Scaling
    param_sizes = [1.5, 2.0, 3.0]
    mean_energies = []
    mean_latencies = []
    
    for m in models:
        subset = [d for d in data if d['model_name'] == m]
        e = [(d['total_energy_joules'] * 1000.0) / max(1, d['total_tokens']) for d in subset]
        l = [d['prefill_latency_ms'] + d['decode_latency_ms'] for d in subset]
        mean_energies.append(np.mean(e))
        mean_latencies.append(np.mean(l))
        
    fig, ax1 = plt.subplots(figsize=(7, 4.2), dpi=300)
    color = '#10B981'
    ax1.set_xlabel('Model Parameter Count (Billion Parameters)', fontweight='bold')
    ax1.set_ylabel('Mean Energy per Token (mJ)', color=color, fontweight='bold')
    line1 = ax1.plot(param_sizes, mean_energies, marker='o', linewidth=2.5, markersize=8, color=color, label='Energy/Token (mJ)')
    ax1.tick_params(axis='y', labelcolor=color)
    ax1.set_ylim(15, 55)
    
    ax2 = ax1.twinx()
    color = '#6366F1'
    ax2.set_ylabel('Mean Latency (ms)', color=color, fontweight='bold')
    line2 = ax2.plot(param_sizes, mean_latencies, marker='s', linewidth=2.5, markersize=8, color=color, linestyle='--', label='Mean Latency (ms)')
    ax2.tick_params(axis='y', labelcolor=color)
    ax2.set_ylim(1500, 4000)
    
    lines = line1 + line2
    labels = [l.get_label() for l in lines]
    ax1.legend(lines, labels, loc='upper left', framealpha=0.9)
    ax1.set_title('Empirical Energy ($E_{AI}$) and Latency Scaling vs Model Size', fontweight='bold', pad=12)
    
    fig3_path = os.path.join(OUTPUT_DIR, "fig_parameter_scaling.png")
    fig.savefig(fig3_path)
    fig.savefig(os.path.join(OUTPUT_DIR, "fig_parameter_scaling.pdf"))
    plt.close(fig)
    print(f"Saved: {fig3_path}")

if __name__ == '__main__':
    plot_all()
