import csv
import matplotlib.pyplot as plt
import numpy as np

with open('Query Analysis_Result.csv', 'r', encoding='utf-8') as f:
    reader = csv.reader(f)
    rows = list(reader)

queries = []
speedups = []
hive_avgs = []
trino_avgs = []

for i in range(len(rows)):
    if rows[i][0].startswith('Q') and len(rows[i][0]) > 1:
        try:
            query_num = int(rows[i][0][1:])
            
            if i + 4 < len(rows) and 'Average' in rows[i+4][0]:
                hive_val = rows[i+4][1].replace(',', '.')
                trino_val = rows[i+4][2].replace(',', '.')
                
                if hive_val and trino_val:
                    hive_avg = float(hive_val)
                    trino_avg = float(trino_val)
                    speedup = hive_avg / trino_avg if trino_avg != 0 else 0
                    
                    queries.append(query_num)
                    hive_avgs.append(hive_avg)
                    trino_avgs.append(trino_avg)
                    speedups.append(speedup)
        except:
            pass

light_queries = [1, 6, 11, 12]
heavy_queries = [2, 3, 4, 5, 7, 8, 9, 10, 13, 14, 15]

fig1, ax1 = plt.subplots(figsize=(20, 7))

color_map = {
    1: '#3b82f6', 2: '#8b5cf6', 3: '#ec4899', 4: '#f43f5e', 5: '#f97316',
    6: '#eab308', 7: '#84cc16', 8: '#22c55e', 9: '#10b981', 10: '#14b8a6',
    11: '#06b6d4', 12: '#0ea5e9', 13: '#6366f1', 14: '#a855f7', 15: '#d946ef'
}

colors1 = [color_map[q] for q in queries]
positions = np.arange(len(queries))
ax1.bar(positions, speedups, color=colors1, alpha=0.8, edgecolor='black', linewidth=0.5, width=0.3)
ax1.set_xlabel('Query Number', fontsize=12, fontweight='bold')
ax1.set_ylabel('Speedup (Hive/Trino)', fontsize=12, fontweight='bold')
ax1.set_title('Speedup by Query Number', fontsize=14, fontweight='bold')
ax1.grid(axis='y', alpha=0.3, linestyle='--')
ax1.set_xticks(positions)
ax1.set_xticklabels([f'Q{q}' for q in queries], fontsize=10)
ax1.margins(x=0.01)

from matplotlib.patches import Patch
legend_elements = [Patch(facecolor=color_map[q], edgecolor='black', label=f'Q{q}') for q in queries]
ax1.legend(handles=legend_elements, loc='upper left', ncol=5, fontsize=9)

plt.tight_layout()
plt.savefig('1_speedup_by_query.png', dpi=300, bbox_inches='tight')
plt.close()

fig2, ax2 = plt.subplots(figsize=(14, 6))
colors = ['#10b981' if q in light_queries else '#f59e0b' for q in queries]
ax2.bar(queries, speedups, color=colors, alpha=0.8, edgecolor='black', linewidth=1.5)
ax2.set_xlabel('Query Number', fontsize=12, fontweight='bold')
ax2.set_ylabel('Speedup (Hive/Trino)', fontsize=12, fontweight='bold')
ax2.set_title('Speedup by Query Category', fontsize=14, fontweight='bold')
ax2.grid(axis='y', alpha=0.3, linestyle='--')
ax2.set_xticks(queries)

from matplotlib.patches import Patch
legend_elements = [Patch(facecolor='#10b981', edgecolor='black', label='Light Operations (Q1, Q6, Q11, Q12)'),
                   Patch(facecolor='#f59e0b', edgecolor='black', label='Heavy Operations (Q2-Q5, Q7-Q10, Q13-Q15)')]
ax2.legend(handles=legend_elements, loc='upper left', fontsize=10)

plt.tight_layout()
plt.savefig('2_speedup_by_category.png', dpi=300, bbox_inches='tight')
plt.close()

fig3, ax3 = plt.subplots(figsize=(14, 6))
x = np.arange(len(queries))
width = 0.35

bars1 = ax3.bar(x - width/2, hive_avgs, width, label='Hive', color='#ef4444', alpha=0.8, edgecolor='#991b1b', linewidth=1.5)
bars2 = ax3.bar(x + width/2, trino_avgs, width, label='Trino', color='#06b6d4', alpha=0.8, edgecolor='#0e7490', linewidth=1.5)

ax3.set_xlabel('Query Number', fontsize=12, fontweight='bold')
ax3.set_ylabel('Execution Time (seconds)', fontsize=12, fontweight='bold')
ax3.set_title('Average Execution Time: Hive vs Trino', fontsize=14, fontweight='bold')
ax3.set_xticks(x)
ax3.set_xticklabels(queries)
ax3.legend(fontsize=10)
ax3.grid(axis='y', alpha=0.3, linestyle='--')

plt.tight_layout()
plt.savefig('3_hive_vs_trino_comparison.png', dpi=300, bbox_inches='tight')
plt.close()

light_speedups = [speedups[i] for i, q in enumerate(queries) if q in light_queries]
heavy_speedups = [speedups[i] for i, q in enumerate(queries) if q in heavy_queries]

light_avg = sum(light_speedups) / len(light_speedups) if light_speedups else 0
heavy_avg = sum(heavy_speedups) / len(heavy_speedups) if heavy_speedups else 0
overall_avg = sum(speedups) / len(speedups) if speedups else 0

print("\n" + "="*60)
print("QUERY PERFORMANCE STATISTICS")
print("="*60)
print(f"\nLight Operations Average Speedup: {light_avg:.2f}x")
print(f"  Queries: Q1, Q6, Q11, Q12")
print(f"  Speedups: {[f'{s:.2f}' for s in light_speedups]}")

print(f"\nHeavy Operations Average Speedup: {heavy_avg:.2f}x")
print(f"  Queries: Q2-Q5, Q7-Q10, Q13-Q15")
print(f"  Speedups: {[f'{s:.2f}' for s in heavy_speedups]}")

print(f"\nOverall Average Speedup: {overall_avg:.2f}x")
print(f"  All 15 queries")

print("\n" + "="*60)
print("FILES CREATED")
print("="*60)
print("1. 1_speedup_by_query.png - Speedup for all queries")
print("2. 2_speedup_by_category.png - Speedup by Light/Heavy category")
print("3. 3_hive_vs_trino_comparison.png - Hive vs Trino execution time")
print("\n" + "="*60)