%% Lab 4 — Line Following: Report Plots & Quantitative Analysis
% Generates comparison figures and prints a summary table for all runs in
% lab4_raw/runs/. Run directly from any working directory in MATLAB.

clear; close all; clc;

%% Configuration
save_figs = true;                       % Export high-res PNG & PDF figures
script_dir = fileparts(mfilename('fullpath'));
runs_dir   = fullfile(script_dir, '..', 'runs');
figs_dir   = fullfile(script_dir, 'figures');

WHEEL_RADIUS = 0.034;                   % [m]
VSAT         = 6.0;                     % [V]
EDGE_MM      = 28.0;                    % [mm] max |e_sl| (3.5 * 8 mm)

if save_figs && ~exist(figs_dir, 'dir')
    mkdir(figs_dir);
end

% Palette (MATLAB default clean colors)
cBlue   = [0.000, 0.447, 0.741];
cOrange = [0.850, 0.325, 0.098];
cGreen  = [0.466, 0.674, 0.188];
cPurple = [0.494, 0.184, 0.556];
cGray   = [0.45,  0.45,  0.45];

%% Load all runs
run_list = { ...
    'run1_easy_fb', 'Easy track (FB, Vmax=0.42)',           inf;   ...
    'run1_hard_fb', 'Run 1 (FB, Vmax=0.50, lifted@14.3s)',  14.32; ...
    'run2_hard_fb', 'Run 2 (FB, Vmax=0.50)',                inf;   ...
    'run3_hard_fb', 'Run 3 (FB, Vmax=0.45)',                inf;   ...
    'run4_hard_fc', 'Run 4 (FC, Vmax=0.50, lost@13.7s)',    13.70; ...
    'run5_hard_fb', 'Run 5 (FB, Vmax=0.42)',                inf;   ...
    'run6_hard_fb', 'Run 6 (FB, Vmax=0.42, LPF)',           inf;   ...
    'run7_hard_fb', 'Run 7 (FB, Vmax=0.45, DB=5mm, LPF)',   inf    ...
};

R = struct();
fprintf('\n%-15s | %6s | %5s | %6s | %6s | %7s | %6s | %11s | %6s | %8s | %7s\n', ...
    'Run', 'Dur[s]', 'D[m]', 'v_avg', 'v_max', 'RMS_esl', 'Edge%', 'Sat(1/2/B)%', 'NegU%', 'rms(dv)', 'mean|du|');
fprintf('%s\n', repmat('-', 1, 112));

for k = 1:size(run_list, 1)
    key    = run_list{k, 1};
    label  = run_list{k, 2};
    t_cut  = run_list{k, 3};

    S = load(fullfile(runs_dir, [key '.mat']));
    d = S.data;

    t      = d.time - d.time(1);
    w1     = d.signals{1}(1, :);
    w2     = d.signals{1}(2, :);
    u1     = d.signals{2}(1, :);
    u2     = d.signals{2}(2, :);
    e_sl   = d.signals{3}(1, :) * 1e3;  % [mm]
    yaw    = d.signals{4}(1, :);        % [rad]
    wr_ref = d.signals{5}(1, :);
    wl_ref = d.signals{5}(2, :);

    v      = 0.5 * (w1 + w2) * WHEEL_RADIUS;
    v_ref  = 0.5 * (wr_ref + wl_ref) * WHEEL_RADIUS;

    % Active window (exclude post-lift or post-line-loss tail for metrics)
    i_start = find(abs(w1) + abs(w2) > 0.5, 1, 'first');
    if isempty(i_start), i_start = 1; end
    i_end = find(t <= t_cut, 1, 'last');
    idx = i_start:i_end;

    dt       = median(diff(t));
    dur_act  = t(i_end) - t(i_start);
    dist_m   = sum(v(idx)) * dt;
    v_avg    = mean(v(idx));
    v_max    = max(v(idx));
    rms_esl  = sqrt(mean(e_sl(idx).^2));
    edge_pct = 100 * mean(abs(e_sl(idx)) >= EDGE_MM - 1.0);
    sat1     = 100 * mean(abs(u1(idx)) >= VSAT - 0.05);
    sat2     = 100 * mean(abs(u2(idx)) >= VSAT - 0.05);
    satB     = 100 * mean(abs(u1(idx)) >= VSAT - 0.05 & abs(u2(idx)) >= VSAT - 0.05);
    neg_u    = 100 * mean(u1(idx) < -0.5 | u2(idx) < -0.5);
    rms_dv   = sqrt(mean(diff(v_ref(idx)).^2)) * 1e3; % [mm/s per step]
    mean_du  = mean(abs(diff(u1(idx))) + abs(diff(u2(idx))));

    fprintf('%-15s | %6.2f | %5.2f | %6.3f | %6.3f | %5.1fmm | %5.1f%% | %3.0f/%3.0f/%3.0f | %5.1f%% | %8.2f | %7.3f\n', ...
        key, dur_act, dist_m, v_avg, v_max, rms_esl, edge_pct, sat1, sat2, satB, neg_u, rms_dv, mean_du);

    R.(key) = struct( ...
        'label', label, 't', t, 'w1', w1, 'w2', w2, 'u1', u1, 'u2', u2, ...
        'e_sl', e_sl, 'yaw', yaw, 'wr_ref', wr_ref, 'wl_ref', wl_ref, ...
        'v', v, 'v_ref', v_ref, 't_cut', t_cut, ...
        'metrics', struct('dur', dur_act, 'dist', dist_m, 'v_avg', v_avg, 'v_max', v_max, ...
                          'rms_esl', rms_esl, 'edge_pct', edge_pct, 'sat1', sat1, 'sat2', sat2, ...
                          'satB', satB, 'neg_u', neg_u, 'rms_dv', rms_dv, 'mean_du', mean_du));
end
fprintf('\n');

%% ========================================================================
%  FIGURE 1: Easy Track vs Hard Track (run1_easy_fb vs run5_hard_fb)
%  ========================================================================
f1 = figure('Color', 'w', 'Position', [80, 80, 900, 520]);
rE = R.run1_easy_fb;
rH = R.run5_hard_fb;

ax1 = subplot(2, 1, 1);
plot(rE.t, rE.e_sl, 'Color', cBlue,   'LineWidth', 1.5); hold on;
plot(rH.t, rH.e_sl, 'Color', cOrange, 'LineWidth', 1.4);
yline( EDGE_MM, 'k--', 'LineWidth', 0.9);
yline(-EDGE_MM, 'k--', 'LineWidth', 0.9);
ylabel('Line Error e_{SL} [mm]', 'FontWeight', 'bold');
title('Easy Track vs Hard Track (Forward/Brake, V_{max} = 0.42 m/s)', 'FontWeight', 'bold');
legend({sprintf('Easy track (RMS = %.1f mm)', rE.metrics.rms_esl), ...
        sprintf('Hard track (RMS = %.1f mm)', rH.metrics.rms_esl), ...
        'Sensor bounds (\pm 28 mm)'}, 'Location', 'southeast');
ylim([-33, 33]); grid on;

ax2 = subplot(2, 1, 2);
plot(rE.t, rE.v, 'Color', cBlue,   'LineWidth', 1.5); hold on;
plot(rH.t, rH.v, 'Color', cOrange, 'LineWidth', 1.4);
xlabel('Time [s]', 'FontWeight', 'bold');
ylabel('Linear Speed v [m/s]', 'FontWeight', 'bold');
legend({sprintf('Easy track (v_{avg} = %.3f m/s)', rE.metrics.v_avg), ...
        sprintf('Hard track (v_{avg} = %.3f m/s)', rH.metrics.v_avg)}, 'Location', 'southeast');
ylim([0, 0.50]); grid on;

linkaxes([ax1, ax2], 'x');
xlim([0, 12.6]);
export_fig(f1, figs_dir, 'lab4_fig1_easy_vs_hard', save_figs);

%% ========================================================================
%  FIGURE 2: Effect of V_max & Saturation (run2 Vmax=0.50 vs run5 Vmax=0.42)
%  ========================================================================
f2 = figure('Color', 'w', 'Position', [100, 80, 900, 560]);
r2 = R.run2_hard_fb;
r5 = R.run5_hard_fb;

ax1 = subplot(2, 1, 1);
plot(r2.t, r2.e_sl, 'Color', cOrange, 'LineWidth', 1.4); hold on;
plot(r5.t, r5.e_sl, 'Color', cBlue,   'LineWidth', 1.5);
yline( EDGE_MM, 'k--', 'LineWidth', 0.9);
yline(-EDGE_MM, 'k--', 'LineWidth', 0.9);
ylabel('Line Error e_{SL} [mm]', 'FontWeight', 'bold');
title('Effect of V_{max} on Tracking & Saturation (Hard Track, FB, Unfiltered)', 'FontWeight', 'bold');
legend({sprintf('Run 2: V_{max}=0.50 m/s (RMS=%.1f mm, Edge=%.1f%%)', r2.metrics.rms_esl, r2.metrics.edge_pct), ...
        sprintf('Run 5: V_{max}=0.42 m/s (RMS=%.1f mm, Edge=%.1f%%)', r5.metrics.rms_esl, r5.metrics.edge_pct), ...
        'Sensor bounds (\pm 28 mm)'}, 'Location', 'southeast');
ylim([-33, 33]); grid on;

ax2 = subplot(2, 1, 2);
plot(r2.t, r2.u2, 'Color', [cOrange, 0.85], 'LineWidth', 1.2); hold on;
plot(r5.t, r5.u2, 'Color', [cBlue,   0.90], 'LineWidth', 1.2);
yline( VSAT, 'k--', 'LineWidth', 0.9);
yline(-VSAT, 'k--', 'LineWidth', 0.9);
xlabel('Time [s]', 'FontWeight', 'bold');
ylabel('Left Motor Voltage u_2 [V]', 'FontWeight', 'bold');
legend({sprintf('Run 2 (Both sat = %.0f%%)', r2.metrics.satB), ...
        sprintf('Run 5 (Both sat = %.0f%%)', r5.metrics.satB), ...
        'Saturation (\pm 6 V)'}, 'Location', 'southeast');
ylim([-6.8, 6.8]); grid on;

linkaxes([ax1, ax2], 'x');
xlim([0, 17.5]);
export_fig(f2, figs_dir, 'lab4_fig2_vmax_comparison', save_figs);

%% ========================================================================
%  FIGURE 3: Forward/Brake vs Forward/Coast (run2_hard_fb vs run4_hard_fc)
%  ========================================================================
f3 = figure('Color', 'w', 'Position', [120, 80, 900, 640]);
rFB = R.run2_hard_fb;
rFC = R.run4_hard_fc;

ax1 = subplot(3, 1, 1);
plot(rFB.t, rFB.e_sl, 'Color', cBlue,   'LineWidth', 1.4); hold on;
plot(rFC.t, rFC.e_sl, 'Color', cOrange, 'LineWidth', 1.4);
xline(rFC.t_cut, 'r:', 'LineWidth', 1.4);
yline( EDGE_MM, 'k--', 'LineWidth', 0.8);
yline(-EDGE_MM, 'k--', 'LineWidth', 0.8);
ylabel('e_{SL} [mm]', 'FontWeight', 'bold');
title('Forward/Brake vs Forward/Coast on Hard Track (V_{max} = 0.50 m/s)', 'FontWeight', 'bold');
legend({'Run 2: Forward/Brake', 'Run 4: Forward/Coast', 'Line lost (FC, 13.7 s)'}, 'Location', 'southwest');
ylim([-33, 33]); grid on;

ax2 = subplot(3, 1, 2);
plot(rFB.t, rFB.v, 'Color', cBlue,   'LineWidth', 1.4); hold on;
plot(rFC.t, rFC.v, 'Color', cOrange, 'LineWidth', 1.4);
xline(rFC.t_cut, 'r:', 'LineWidth', 1.4);
ylabel('Linear Speed v [m/s]', 'FontWeight', 'bold');
legend({sprintf('FB (v_{avg}=%.3f, v_{max}=%.3f m/s)', rFB.metrics.v_avg, rFB.metrics.v_max), ...
        sprintf('FC (v_{avg}=%.3f, v_{max}=%.3f m/s)', rFC.metrics.v_avg, rFC.metrics.v_max)}, 'Location', 'southwest');
ylim([0, 0.52]); grid on;

ax3 = subplot(3, 1, 3);
plot(rFC.t, rFC.u1, 'Color', cBlue,   'LineWidth', 1.1); hold on;
plot(rFC.t, rFC.u2, 'Color', cOrange, 'LineWidth', 1.1);
xline(rFC.t_cut, 'r:', 'LineWidth', 1.4);
yline( VSAT, 'k--', 'LineWidth', 0.8);
yline(-VSAT, 'k--', 'LineWidth', 0.8);
xlabel('Time [s]', 'FontWeight', 'bold');
ylabel('FC Voltages [V]', 'FontWeight', 'bold');
legend({'u_1 (Right, FC)', 'u_2 (Left, FC)'}, 'Location', 'southwest');
ylim([-6.8, 6.8]); grid on;

linkaxes([ax1, ax2, ax3], 'x');
xlim([0, 16.5]);
export_fig(f3, figs_dir, 'lab4_fig3_fb_vs_fc', save_figs);

%% ========================================================================
%  FIGURE 4: Effect of Low-Pass Filter on v_ref (run5 vs run6 vs run7)
%  ========================================================================
f4 = figure('Color', 'w', 'Position', [140, 80, 900, 660]);
r6 = R.run6_hard_fb;
r7 = R.run7_hard_fb;
t_win = [2.0, 9.0]; % Zoomed window highlighting cornering transitions

ax1 = subplot(3, 1, 1);
plot(r5.t, r5.v_ref, 'Color', cGray,   'LineWidth', 1.2); hold on;
plot(r6.t, r6.v_ref, 'Color', cBlue,   'LineWidth', 1.6);
plot(r7.t, r7.v_ref, 'Color', cGreen,  'LineWidth', 1.6);
ylabel('v_{ref} [m/s]', 'FontWeight', 'bold');
title('Effect of Low-Pass Filter on v_{ref} & Deadband (Zoom 2–9 s)', 'FontWeight', 'bold');
legend({sprintf('Run 5: No filter (rms \\Delta v_{ref} = %.1f mm/s)', r5.metrics.rms_dv), ...
        sprintf('Run 6: LPF, V_{max}=0.42 (rms \\Delta v_{ref} = %.1f mm/s)', r6.metrics.rms_dv), ...
        sprintf('Run 7: LPF, V_{max}=0.45, DB=5mm (rms \\Delta v_{ref} = %.1f mm/s)', r7.metrics.rms_dv)}, ...
        'Location', 'southwest');
ylim([0.10, 0.50]); grid on;

ax2 = subplot(3, 1, 2);
plot(r5.t, r5.v, 'Color', cGray,   'LineWidth', 1.1); hold on;
plot(r6.t, r6.v, 'Color', cBlue,   'LineWidth', 1.5);
plot(r7.t, r7.v, 'Color', cGreen,  'LineWidth', 1.5);
ylabel('Measured v [m/s]', 'FontWeight', 'bold');
legend({'Run 5 (Unfiltered)', 'Run 6 (LPF, 0.42)', 'Run 7 (LPF, 0.45, DB=5mm)'}, 'Location', 'southwest');
ylim([0.10, 0.48]); grid on;

ax3 = subplot(3, 1, 3);
plot(r5.t, r5.u1, 'Color', [cGray, 0.75], 'LineWidth', 1.0); hold on;
plot(r7.t, r7.u1, 'Color', cGreen,        'LineWidth', 1.3);
yline( VSAT, 'k--', 'LineWidth', 0.8);
yline(-VSAT, 'k--', 'LineWidth', 0.8);
xlabel('Time [s]', 'FontWeight', 'bold');
ylabel('Right Voltage u_1 [V]', 'FontWeight', 'bold');
legend({sprintf('Run 5 (mean |\\Delta u| = %.2f V/step)', r5.metrics.mean_du), ...
        sprintf('Run 7 (mean |\\Delta u| = %.2f V/step)', r7.metrics.mean_du)}, 'Location', 'southwest');
ylim([-6.8, 6.8]); grid on;

linkaxes([ax1, ax2, ax3], 'x');
xlim(t_win);
export_fig(f4, figs_dir, 'lab4_fig4_filter_effect', save_figs);

%% ========================================================================
%  FIGURE 5: Final Configuration Detailed Telemetry (run7_hard_fb)
%  ========================================================================
f5 = figure('Color', 'w', 'Position', [160, 80, 920, 680]);

ax1 = subplot(3, 1, 1);
plot(r7.t, r7.wr_ref, '--', 'Color', [cBlue,   0.7], 'LineWidth', 1.2); hold on;
plot(r7.t, r7.wl_ref, '--', 'Color', [cOrange, 0.7], 'LineWidth', 1.2);
plot(r7.t, r7.w1,     '-',  'Color', cBlue,          'LineWidth', 1.4);
plot(r7.t, r7.w2,     '-',  'Color', cOrange,        'LineWidth', 1.4);
ylabel('Wheel Speed [rad/s]', 'FontWeight', 'bold');
title('Final Configuration Telemetry — Run 7 (FB, V_{max}=0.45 m/s, DB=5 mm, LPF)', 'FontWeight', 'bold');
legend({'\omega_{r,ref}', '\omega_{l,ref}', '\omega_1 (Right)', '\omega_2 (Left)'}, ...
       'Orientation', 'horizontal', 'Location', 'south');
ylim([-1, 16.5]); grid on;

ax2 = subplot(3, 1, 2);
plot(r7.t, r7.u1, 'Color', cBlue,   'LineWidth', 1.2); hold on;
plot(r7.t, r7.u2, 'Color', cOrange, 'LineWidth', 1.2);
yline( VSAT, 'k--', 'LineWidth', 0.8);
yline(-VSAT, 'k--', 'LineWidth', 0.8);
ylabel('Control Voltage [V]', 'FontWeight', 'bold');
legend({'u_1 (Right)', 'u_2 (Left)', 'Saturation (\pm 6 V)'}, ...
       'Orientation', 'horizontal', 'Location', 'south');
ylim([-6.8, 6.8]); grid on;

ax3 = subplot(3, 1, 3);
plot(r7.t, r7.e_sl, 'Color', cPurple, 'LineWidth', 1.4); hold on;
yline( 5.0,     'g--', 'LineWidth', 1.0);
yline(-5.0,     'g--', 'LineWidth', 1.0);
yline( EDGE_MM, 'r--', 'LineWidth', 0.9);
yline(-EDGE_MM, 'r--', 'LineWidth', 0.9);
xlabel('Time [s]', 'FontWeight', 'bold');
ylabel('Line Error e_{SL} [mm]', 'FontWeight', 'bold');
legend({'e_{SL}', 'Deadband (\pm 5 mm)', '', 'Sensor bounds (\pm 28 mm)'}, ...
       'Orientation', 'horizontal', 'Location', 'south');
ylim([-33, 33]); grid on;

linkaxes([ax1, ax2, ax3], 'x');
xlim([0, r7.t(end)]);
export_fig(f5, figs_dir, 'lab4_fig5_run7_detailed', save_figs);

%% ========================================================================
%  FIGURE 6: Summary Comparison Across Hard-Track Runs (Run 2 -> Run 7)
%  ========================================================================
f6 = figure('Color', 'w', 'Position', [180, 100, 960, 420]);
keys_h  = {'run2_hard_fb', 'run3_hard_fb', 'run4_hard_fc', 'run5_hard_fb', 'run6_hard_fb', 'run7_hard_fb'};
names_h = {'Run 2\newlineFB 0.50', 'Run 3\newlineFB 0.45', 'Run 4\newlineFC 0.50*', ...
           'Run 5\newlineFB 0.42', 'Run 6\newlineFB 0.42+LPF', 'Run 7\newlineFB 0.45+LPF'};

nH = numel(keys_h);
m_rms  = zeros(1, nH);
m_satB = zeros(1, nH);
m_dv   = zeros(1, nH);
for i = 1:nH
    M = R.(keys_h{i}).metrics;
    m_rms(i)  = M.rms_esl;
    m_satB(i) = M.satB;
    m_dv(i)   = M.rms_dv;
end

subplot(1, 3, 1);
bar(m_rms, 'FaceColor', cBlue);
set(gca, 'XTick', 1:nH, 'XTickLabel', names_h, 'FontSize', 8);
ylabel('RMS e_{SL} [mm]', 'FontWeight', 'bold');
title('Tracking Error'); grid on;

subplot(1, 3, 2);
bar(m_satB, 'FaceColor', cOrange);
set(gca, 'XTick', 1:nH, 'XTickLabel', names_h, 'FontSize', 8);
ylabel('Both Motors Saturated [%]', 'FontWeight', 'bold');
title('Dual Saturation Time'); grid on;

subplot(1, 3, 3);
bar(m_dv, 'FaceColor', cGreen);
set(gca, 'XTick', 1:nH, 'XTickLabel', names_h, 'FontSize', 8);
ylabel('RMS \Delta v_{ref} [mm/s / step]', 'FontWeight', 'bold');
title('Speed Command Smoothness'); grid on;

sgtitle('Hard-Track Tuning Progression (*Run 4 FC lost line at 13.7 s)', 'FontWeight', 'bold');
export_fig(f6, figs_dir, 'lab4_fig6_summary_bars', save_figs);

if save_figs
    fprintf('All figures saved to: %s\n', figs_dir);
end

%% Helper function to export figures cleanly
function export_fig(fig_handle, out_dir, base_name, do_save)
    if ~do_save, return; end
    png_path = fullfile(out_dir, [base_name '.png']);
    pdf_path = fullfile(out_dir, [base_name '.pdf']);
    if exist('exportgraphics', 'file') == 2
        exportgraphics(fig_handle, png_path, 'Resolution', 300);
        exportgraphics(fig_handle, pdf_path, 'ContentType', 'vector');
    else
        saveas(fig_handle, png_path);
        saveas(fig_handle, pdf_path);
    end
end
