module CollateNeuralData
using NeuralAnalysis, BehaviouralAnalysis
using NeuralAnalysis: EventRasters, DataProcessingHierarchyTools
using NeuralAnalysis.DataProcessingHierarchyTools:MAT
using BehaviouralAnalysis: TrialsAnalysis

function collate_session(session::String, args_c;kvs...) 
    cd(session) do
        collate_session(sargs_c;kvs...)
    end
 end

function collate_session(sargs_c = BehaviouralAnalysis.SaccadesArgs(BehaviouralAnalysis.PlexonTimeReference(), BehaviouralAnalysis.CorrectSaccade());do_save=true, create_rasters=false)
    Q = Dict{String,Any}()
    settings = BehaviouralAnalysis.ExperimentSettings(BehaviouralAnalysis.ExperimentSettingsArgs())
    trials = TrialsAnalysis.get_trials()
    saccades = BehaviouralAnalysis.Saccades(sargs_c)
    ttrials = trials[saccades.trialidx]
    Q["trial_start"] = [1000*TrialsAnalysis.get_trial_start(trial) for trial in ttrials]
    Q["fixation_start"] = 1000*[TrialsAnalysis.get_trial_start(trial) + trial.fix_start for trial in ttrials]
    Q["target1_onset"] = 1000*[TrialsAnalysis.get_trial_start(trial) + trial.stimulus[1].onset for trial in ttrials]
    Q["target1_offset"] = 1000*[TrialsAnalysis.get_trial_start(trial) + trial.stimulus[1].offset for trial in ttrials]
    Q["target1_location"] = [trial.stimulus[1].locidx for trial in ttrials]
    Q["stim2_onset"] = 1000*[TrialsAnalysis.get_trial_start(trial) + trial.stimulus[2].onset for trial in ttrials]
    Q["stim2_offset"] = 1000*[TrialsAnalysis.get_trial_start(trial) + trial.stimulus[2].offset for trial in ttrials]
    Q["stim2_id"] = [trial.stimulus[2].id for trial in ttrials]
    Q["stim2_location"] = [trial.stimulus[2].locidx for trial in ttrials]
    Q["response_cue_onset"] = 1000*[TrialsAnalysis.get_trial_start(trial) + trial.response_on for trial in ttrials]
    Q["saccade_onset"] = saccades.onset
    # get the saccade location as an index
    sloc = BehaviouralAnalysis.toidx(saccades.endpos, settings)
    Q["saccade_location"] = sloc
    if typeof(sargs_c.stype) <: BehaviouralAnalysis.CorrectSaccade
        Q["reward_onset"] = 1000*[TrialsAnalysis.get_trial_start(trial) + trial.reward_on for trial in ttrials]
    else
        Q["failure_onset"] = 1000*[TrialsAnalysis.get_trial_start(trial) + trial.failure for trial in ttrials]
    end
    cells = DataProcessingHierarchyTools.get_level_dirs("cell")
    Q["cellnames"] =  [DataProcessingHierarchyTools.get_shortname(c) for c in cells]
    timestamps = Vector{Float64}[]
    for c in cells
        cd(c) do
            unit = MAT.matread("unit.mat")
            push!(timestamps, vec(unit["timestamps"]))
        end
    end
    Q["spiketimes"] = timestamps
    if create_rasters
        target1_onset = Q["target1_onset"]
        reward_onset = Q["reward_onset"]
        Q["rasters"] = [Dict(string(f) => getfield(EventRasters.Raster(vec(_timestamps), target1_onset, -300.0, minimum(reward_onset - target1_onset)),f) for f in [:events, :trialidx]) for _timestamps in timestamps]
    end
    if do_save
        MAT.matwrite("$(session)_collated_data.mat", Q)
    end
    Q
end

end # module
