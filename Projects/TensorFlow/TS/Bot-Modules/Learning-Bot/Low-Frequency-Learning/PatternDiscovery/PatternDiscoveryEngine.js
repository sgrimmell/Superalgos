/**
 * PatternDiscoveryEngine.js
 *
 * A flexible deep learning framework for discovering patterns in market data.
 * Can be configured for various pattern detection tasks:
 * - Bearish patterns (market downturns)
 * - Bullish patterns (market uptrends)
 * - Volatility patterns
 * - Trend reversals
 * - Volume anomalies
 * - Custom pattern definitions
 *
 * Author: Superalgos Community
 * License: Apache 2.0
 */

const tf = require('@tensorflow/tfjs-node');

class PatternDiscoveryEngine {
    constructor(config = {}) {
        this.config = {
            // Pattern configuration
            patternType: config.patternType || 'bearish',          // bearish, bullish, volatility, reversal, custom
            predictionHorizon: config.predictionHorizon || 5,       // candles ahead to predict
            thresholdPercent: config.thresholdPercent || 2.0,       // % change threshold for pattern detection

            // Model architecture
            modelType: config.modelType || 'lstm',                  // lstm, gru, dense, conv1d, transformer
            sequenceLength: config.sequenceLength || 60,            // lookback window
            hiddenUnits: config.hiddenUnits || [128, 64, 32],       // neurons per layer
            dropoutRate: config.dropoutRate || 0.2,

            // Training configuration
            epochs: config.epochs || 100,
            batchSize: config.batchSize || 32,
            learningRate: config.learningRate || 0.001,
            validationSplit: config.validationSplit || 0.2,
            earlyStopping: config.earlyStopping !== false,
            patience: config.patience || 10,

            // Feature configuration
            features: config.features || ['price', 'volume', 'technicals'],
            customFeatures: config.customFeatures || [],

            // Output configuration
            outputType: config.outputType || 'binary',              // binary, probability, regression, multiclass
            classLabels: config.classLabels || ['no_pattern', 'pattern_detected'],

            ...config
        };

        this.model = null;
        this.featureScalers = {};
        this.trainingHistory = null;
        this.patternStats = {};
    }

    /**
     * Build the neural network model based on configuration
     */
    buildModel(inputShape) {
        const { modelType, hiddenUnits, dropoutRate, outputType, classLabels } = this.config;

        const model = tf.sequential();

        switch (modelType) {
            case 'lstm':
                this._buildLSTMModel(model, inputShape, hiddenUnits, dropoutRate);
                break;
            case 'gru':
                this._buildGRUModel(model, inputShape, hiddenUnits, dropoutRate);
                break;
            case 'conv1d':
                this._buildConv1DModel(model, inputShape, hiddenUnits, dropoutRate);
                break;
            case 'transformer':
                this._buildTransformerModel(model, inputShape, hiddenUnits, dropoutRate);
                break;
            case 'dense':
            default:
                this._buildDenseModel(model, inputShape, hiddenUnits, dropoutRate);
        }

        // Output layer based on output type
        const outputUnits = outputType === 'multiclass' ? classLabels.length : 1;
        const outputActivation = this._getOutputActivation(outputType);

        model.add(tf.layers.dense({
            units: outputUnits,
            activation: outputActivation,
            name: 'output_layer'
        }));

        // Compile with appropriate loss and metrics
        const { loss, metrics } = this._getCompileConfig(outputType);

        model.compile({
            optimizer: tf.train.adam(this.config.learningRate),
            loss: loss,
            metrics: metrics
        });

        this.model = model;
        return model;
    }

    _buildLSTMModel(model, inputShape, hiddenUnits, dropoutRate) {
        // First LSTM layer
        model.add(tf.layers.lstm({
            units: hiddenUnits[0],
            returnSequences: hiddenUnits.length > 1,
            inputShape: inputShape,
            name: 'lstm_1'
        }));
        model.add(tf.layers.dropout({ rate: dropoutRate }));

        // Additional LSTM layers
        for (let i = 1; i < hiddenUnits.length; i++) {
            const isLast = i === hiddenUnits.length - 1;
            model.add(tf.layers.lstm({
                units: hiddenUnits[i],
                returnSequences: !isLast,
                name: `lstm_${i + 1}`
            }));
            model.add(tf.layers.dropout({ rate: dropoutRate }));
        }
    }

    _buildGRUModel(model, inputShape, hiddenUnits, dropoutRate) {
        model.add(tf.layers.gru({
            units: hiddenUnits[0],
            returnSequences: hiddenUnits.length > 1,
            inputShape: inputShape,
            name: 'gru_1'
        }));
        model.add(tf.layers.dropout({ rate: dropoutRate }));

        for (let i = 1; i < hiddenUnits.length; i++) {
            const isLast = i === hiddenUnits.length - 1;
            model.add(tf.layers.gru({
                units: hiddenUnits[i],
                returnSequences: !isLast,
                name: `gru_${i + 1}`
            }));
            model.add(tf.layers.dropout({ rate: dropoutRate }));
        }
    }

    _buildConv1DModel(model, inputShape, hiddenUnits, dropoutRate) {
        model.add(tf.layers.conv1d({
            filters: hiddenUnits[0],
            kernelSize: 3,
            activation: 'relu',
            inputShape: inputShape,
            name: 'conv1d_1'
        }));
        model.add(tf.layers.maxPooling1d({ poolSize: 2 }));
        model.add(tf.layers.dropout({ rate: dropoutRate }));

        for (let i = 1; i < hiddenUnits.length - 1; i++) {
            model.add(tf.layers.conv1d({
                filters: hiddenUnits[i],
                kernelSize: 3,
                activation: 'relu',
                name: `conv1d_${i + 1}`
            }));
            model.add(tf.layers.dropout({ rate: dropoutRate }));
        }

        model.add(tf.layers.flatten());
        model.add(tf.layers.dense({
            units: hiddenUnits[hiddenUnits.length - 1],
            activation: 'relu',
            name: 'dense_pre_output'
        }));
    }

    _buildTransformerModel(model, inputShape, hiddenUnits, dropoutRate) {
        // Simplified transformer-like architecture using attention
        model.add(tf.layers.dense({
            units: hiddenUnits[0],
            activation: 'relu',
            inputShape: inputShape,
            name: 'transformer_embed'
        }));

        // Multi-head self-attention simulation using dense layers
        model.add(tf.layers.flatten());

        for (let i = 0; i < hiddenUnits.length; i++) {
            model.add(tf.layers.dense({
                units: hiddenUnits[i],
                activation: 'relu',
                name: `transformer_block_${i + 1}`
            }));
            model.add(tf.layers.dropout({ rate: dropoutRate }));
        }
    }

    _buildDenseModel(model, inputShape, hiddenUnits, dropoutRate) {
        // Flatten if needed
        model.add(tf.layers.flatten({ inputShape: inputShape }));

        for (let i = 0; i < hiddenUnits.length; i++) {
            model.add(tf.layers.dense({
                units: hiddenUnits[i],
                activation: 'relu',
                name: `dense_${i + 1}`
            }));
            model.add(tf.layers.dropout({ rate: dropoutRate }));
        }
    }

    _getOutputActivation(outputType) {
        switch (outputType) {
            case 'binary':
            case 'probability':
                return 'sigmoid';
            case 'multiclass':
                return 'softmax';
            case 'regression':
                return 'linear';
            default:
                return 'sigmoid';
        }
    }

    _getCompileConfig(outputType) {
        switch (outputType) {
            case 'binary':
            case 'probability':
                return {
                    loss: 'binaryCrossentropy',
                    metrics: ['accuracy', 'precision', 'recall']
                };
            case 'multiclass':
                return {
                    loss: 'categoricalCrossentropy',
                    metrics: ['accuracy']
                };
            case 'regression':
                return {
                    loss: 'meanSquaredError',
                    metrics: ['mse', 'mae']
                };
            default:
                return {
                    loss: 'binaryCrossentropy',
                    metrics: ['accuracy']
                };
        }
    }

    /**
     * Train the model on provided data
     */
    async train(features, labels, callbacks = {}) {
        if (!this.model) {
            const inputShape = [features.shape[1], features.shape[2]];
            this.buildModel(inputShape);
        }

        const { epochs, batchSize, validationSplit, earlyStopping, patience } = this.config;

        const fitCallbacks = [];

        // Early stopping
        if (earlyStopping) {
            fitCallbacks.push(tf.callbacks.earlyStopping({
                monitor: 'val_loss',
                patience: patience,
                restoreBestWeights: true
            }));
        }

        // Custom callbacks
        if (callbacks.onEpochEnd) {
            fitCallbacks.push({
                onEpochEnd: callbacks.onEpochEnd
            });
        }

        if (callbacks.onBatchEnd) {
            fitCallbacks.push({
                onBatchEnd: callbacks.onBatchEnd
            });
        }

        console.log('='.repeat(60));
        console.log(`Training Pattern Discovery Model: ${this.config.patternType}`);
        console.log(`Model Type: ${this.config.modelType.toUpperCase()}`);
        console.log(`Sequence Length: ${this.config.sequenceLength}`);
        console.log(`Epochs: ${epochs}, Batch Size: ${batchSize}`);
        console.log('='.repeat(60));

        this.model.summary();

        this.trainingHistory = await this.model.fit(features, labels, {
            epochs: epochs,
            batchSize: batchSize,
            validationSplit: validationSplit,
            shuffle: true,
            callbacks: fitCallbacks,
            verbose: 1
        });

        this._computePatternStats(this.trainingHistory);

        return this.trainingHistory;
    }

    /**
     * Make predictions on new data
     */
    predict(features) {
        if (!this.model) {
            throw new Error('Model not trained. Call train() first.');
        }

        const predictions = this.model.predict(features);
        return predictions;
    }

    /**
     * Predict with pattern interpretation
     */
    async predictWithAnalysis(features) {
        const predictions = this.predict(features);
        const predArray = await predictions.array();
        predictions.dispose();

        return predArray.map((pred, idx) => {
            const probability = Array.isArray(pred) ? pred[0] : pred;
            return {
                index: idx,
                probability: probability,
                patternDetected: probability >= 0.5,
                confidence: this._calculateConfidence(probability),
                interpretation: this._interpretPrediction(probability)
            };
        });
    }

    _calculateConfidence(probability) {
        // Distance from 0.5 threshold indicates confidence
        return Math.abs(probability - 0.5) * 2;
    }

    _interpretPrediction(probability) {
        const { patternType, thresholdPercent, predictionHorizon } = this.config;

        if (probability >= 0.8) {
            return `Strong ${patternType} pattern detected. High likelihood of ${thresholdPercent}%+ move within ${predictionHorizon} periods.`;
        } else if (probability >= 0.6) {
            return `Moderate ${patternType} pattern. Elevated probability of ${patternType} movement.`;
        } else if (probability >= 0.4) {
            return `Weak/uncertain signal. Pattern indicators are mixed.`;
        } else if (probability >= 0.2) {
            return `Low probability of ${patternType} pattern. Conditions favor opposite movement.`;
        } else {
            return `Very low ${patternType} probability. Strong counter-indicators present.`;
        }
    }

    _computePatternStats(history) {
        const { loss, val_loss, acc, val_acc } = history.history;

        this.patternStats = {
            finalLoss: loss[loss.length - 1],
            finalValLoss: val_loss ? val_loss[val_loss.length - 1] : null,
            finalAccuracy: acc ? acc[acc.length - 1] : null,
            finalValAccuracy: val_acc ? val_acc[val_acc.length - 1] : null,
            totalEpochs: loss.length,
            convergenceEpoch: this._findConvergenceEpoch(val_loss || loss)
        };
    }

    _findConvergenceEpoch(losses) {
        let minLoss = Infinity;
        let minEpoch = 0;
        for (let i = 0; i < losses.length; i++) {
            if (losses[i] < minLoss) {
                minLoss = losses[i];
                minEpoch = i + 1;
            }
        }
        return minEpoch;
    }

    /**
     * Save the trained model
     */
    async saveModel(path) {
        if (!this.model) {
            throw new Error('No model to save.');
        }
        await this.model.save(`file://${path}`);

        // Save configuration and scalers
        const fs = require('fs');
        fs.writeFileSync(`${path}/config.json`, JSON.stringify(this.config, null, 2));
        fs.writeFileSync(`${path}/scalers.json`, JSON.stringify(this.featureScalers, null, 2));
        fs.writeFileSync(`${path}/stats.json`, JSON.stringify(this.patternStats, null, 2));

        console.log(`Model saved to: ${path}`);
    }

    /**
     * Load a previously trained model
     */
    async loadModel(path) {
        this.model = await tf.loadLayersModel(`file://${path}/model.json`);

        const fs = require('fs');
        if (fs.existsSync(`${path}/config.json`)) {
            this.config = JSON.parse(fs.readFileSync(`${path}/config.json`, 'utf8'));
        }
        if (fs.existsSync(`${path}/scalers.json`)) {
            this.featureScalers = JSON.parse(fs.readFileSync(`${path}/scalers.json`, 'utf8'));
        }
        if (fs.existsSync(`${path}/stats.json`)) {
            this.patternStats = JSON.parse(fs.readFileSync(`${path}/stats.json`, 'utf8'));
        }

        console.log(`Model loaded from: ${path}`);
    }

    /**
     * Get model summary and statistics
     */
    getModelInfo() {
        return {
            config: this.config,
            patternStats: this.patternStats,
            modelSummary: this.model ? this.model.summary() : null
        };
    }
}

module.exports = { PatternDiscoveryEngine };
